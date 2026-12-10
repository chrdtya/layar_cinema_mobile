<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\MovieResource;
use App\Models\Showtime;
use App\Services\BookingService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ShowtimeController extends Controller
{
    /** Showtime details plus the full seat map with live availability. */
    public function show(Request $request, Showtime $showtime, BookingService $service): JsonResponse
    {
        $service->releaseExpired($showtime->id);
        $showtime->load(['movie', 'studio.cinema', 'studio.seats']);

        $taken = array_flip($service->takenSeatIds($showtime));

        // Seats held by this user's own pending booking show as "mine".
        $mine = [];
        if ($user = $request->user('sanctum')) {
            $mine = array_flip(
                $user->bookings()
                    ->where('showtime_id', $showtime->id)
                    ->where('status', 'pending')
                    ->with('bookingSeats')
                    ->get()
                    ->flatMap(fn ($b) => $b->bookingSeats->pluck('seat_id'))
                    ->all()
            );
        }

        $rows = $showtime->studio->seats
            ->sortBy(fn ($s) => sprintf('%s%03d', $s->row, $s->col))
            ->groupBy('row')
            ->map(fn ($seats, $row) => [
                'row' => $row,
                'seats' => $seats->map(fn ($s) => [
                    'id' => $s->id,
                    'label' => $s->label,
                    'number' => $s->number,
                    'col' => $s->col,
                    'type' => $s->type,
                    'price' => $showtime->priceFor($s),
                    'status' => isset($taken[$s->id]) ? (isset($mine[$s->id]) ? 'mine' : 'taken') : 'available',
                ])->values(),
            ])->values();

        return response()->json([
            'id' => $showtime->id,
            'starts_at' => $showtime->starts_at->toIso8601String(),
            'price' => $showtime->price,
            'sweetbox_price' => $showtime->sweetbox_price,
            'service_fee_per_seat' => BookingService::SERVICE_FEE_PER_SEAT,
            'max_seats' => BookingService::MAX_SEATS,
            'studio' => [
                'name' => $showtime->studio->name,
                'format' => $showtime->studio->format,
                'cols' => $showtime->studio->cols,
            ],
            'cinema' => [
                'name' => $showtime->studio->cinema->name,
                'address' => $showtime->studio->cinema->address,
            ],
            'movie' => new MovieResource($showtime->movie),
            'rows' => $rows,
        ]);
    }
}
