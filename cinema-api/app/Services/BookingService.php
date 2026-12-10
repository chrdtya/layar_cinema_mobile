<?php

namespace App\Services;

use App\Models\Booking;
use App\Models\BookingSeat;
use App\Models\Seat;
use App\Models\Showtime;
use App\Models\User;
use Illuminate\Database\QueryException;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class BookingService
{
    public const MAX_SEATS = 8;
    public const SERVICE_FEE_PER_SEAT = 4000;

    /**
     * Frees seats held by pending bookings whose hold has run out.
     * Pass a showtime id to limit the clean-up to one show.
     */
    public function releaseExpired(?int $showtimeId = null): int
    {
        $query = Booking::query()
            ->where('status', 'pending')
            ->where('expires_at', '<', now());

        if ($showtimeId) {
            $query->where('showtime_id', $showtimeId);
        }

        $count = 0;
        $query->chunkById(100, function ($bookings) use (&$count) {
            foreach ($bookings as $booking) {
                DB::transaction(function () use ($booking) {
                    $booking->bookingSeats()->delete();
                    $booking->update(['status' => 'expired']);
                });
                $count++;
            }
        });

        return $count;
    }

    /** Seat ids that are held or sold for a showtime. */
    public function takenSeatIds(Showtime $showtime): array
    {
        return BookingSeat::where('showtime_id', $showtime->id)->pluck('seat_id')->all();
    }

    /**
     * Holds the given seats for the user. The showtime row is locked so two
     * customers cannot grab the same seat at the same moment; the unique key on
     * booking_seats is the final safety net.
     *
     * @param  array<int>  $seatIds
     */
    public function hold(User $user, Showtime $showtime, array $seatIds): Booking
    {
        $seatIds = array_values(array_unique(array_map('intval', $seatIds)));

        if (count($seatIds) === 0 || count($seatIds) > self::MAX_SEATS) {
            throw ValidationException::withMessages([
                'seat_ids' => ['Choose between 1 and '.self::MAX_SEATS.' seats.'],
            ]);
        }

        if ($showtime->starts_at->isPast()) {
            throw ValidationException::withMessages([
                'showtime_id' => ['This show has already started.'],
            ]);
        }

        $this->releaseExpired($showtime->id);

        try {
            return DB::transaction(function () use ($user, $showtime, $seatIds) {
                Showtime::whereKey($showtime->id)->lockForUpdate()->first();

                // A customer re-entering seat selection replaces their own pending hold.
                Booking::where('user_id', $user->id)
                    ->where('showtime_id', $showtime->id)
                    ->where('status', 'pending')
                    ->get()
                    ->each(function (Booking $old) {
                        $old->bookingSeats()->delete();
                        $old->update(['status' => 'cancelled']);
                    });

                $seats = Seat::where('studio_id', $showtime->studio_id)
                    ->whereIn('id', $seatIds)
                    ->get();

                if ($seats->count() !== count($seatIds)) {
                    throw ValidationException::withMessages([
                        'seat_ids' => ['One or more seats do not exist in this studio.'],
                    ]);
                }

                $taken = BookingSeat::where('showtime_id', $showtime->id)
                    ->whereIn('seat_id', $seatIds)
                    ->with('seat')
                    ->get();

                if ($taken->isNotEmpty()) {
                    $labels = $taken->map(fn ($bs) => $bs->seat->label)->implode(', ');
                    throw ValidationException::withMessages([
                        'seat_ids' => ["Seat {$labels} was just taken. Please pick another seat."],
                    ])->status(409);
                }

                $subtotal = $seats->sum(fn (Seat $s) => $showtime->priceFor($s));
                $fee = self::SERVICE_FEE_PER_SEAT * $seats->count();

                $booking = Booking::create([
                    'code' => $this->newCode(),
                    'user_id' => $user->id,
                    'showtime_id' => $showtime->id,
                    'status' => 'pending',
                    'seat_labels' => $seats->sortBy(fn (Seat $s) => sprintf('%s%03d', $s->row, $s->number))->map(fn (Seat $s) => $s->label)->implode(', '),
                    'subtotal' => $subtotal,
                    'service_fee' => $fee,
                    'total' => $subtotal + $fee,
                    'expires_at' => now()->addMinutes(Booking::HOLD_MINUTES),
                ]);

                foreach ($seats as $seat) {
                    BookingSeat::create([
                        'booking_id' => $booking->id,
                        'showtime_id' => $showtime->id,
                        'seat_id' => $seat->id,
                        'price' => $showtime->priceFor($seat),
                    ]);
                }

                return $booking;
            });
        } catch (QueryException $e) {
            // Unique (showtime_id, seat_id) violated by a concurrent request.
            if (($e->errorInfo[1] ?? null) === 1062 || str_contains($e->getMessage(), 'UNIQUE')) {
                throw ValidationException::withMessages([
                    'seat_ids' => ['Some seats were just taken. Please refresh the seat map.'],
                ])->status(409);
            }
            throw $e;
        }
    }

    /** Simulated payment: marks a pending booking as paid. */
    public function pay(Booking $booking, string $method): Booking
    {
        return DB::transaction(function () use ($booking, $method) {
            $booking = Booking::whereKey($booking->id)->lockForUpdate()->firstOrFail();

            if ($booking->status === 'paid') {
                return $booking;
            }

            if ($booking->isHoldExpired()) {
                $booking->bookingSeats()->delete();
                $booking->update(['status' => 'expired']);
                throw ValidationException::withMessages([
                    'booking' => ['Your seat hold has expired. Please choose your seats again.'],
                ])->status(410);
            }

            if ($booking->status !== 'pending') {
                throw ValidationException::withMessages([
                    'booking' => ["A {$booking->status} booking cannot be paid."],
                ]);
            }

            $booking->update([
                'status' => 'paid',
                'payment_method' => $method,
                'paid_at' => now(),
            ]);

            return $booking;
        });
    }

    /** Cancels a pending booking, or a paid one up to 2 hours before the show. */
    public function cancel(Booking $booking): Booking
    {
        $booking->loadMissing('showtime');

        if ($booking->status === 'paid' && $booking->showtime->starts_at->lt(now()->addHours(2))) {
            throw ValidationException::withMessages([
                'booking' => ['Paid tickets can only be cancelled up to 2 hours before the show.'],
            ]);
        }

        if (! in_array($booking->status, ['pending', 'paid'], true)) {
            throw ValidationException::withMessages([
                'booking' => ["This booking is already {$booking->status}."],
            ]);
        }

        DB::transaction(function () use ($booking) {
            $booking->bookingSeats()->delete();
            $booking->update(['status' => 'cancelled']);
        });

        return $booking->refresh();
    }

    private function newCode(): string
    {
        do {
            $code = 'CX'.strtoupper(Str::random(8));
        } while (Booking::where('code', $code)->exists());

        return $code;
    }
}
