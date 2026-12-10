<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\BookingResource;
use App\Models\Booking;
use App\Models\Showtime;
use App\Services\BookingService;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class BookingController extends Controller
{
    public function __construct(private BookingService $service)
    {
    }

    public function index(Request $request): AnonymousResourceCollection
    {
        $this->service->releaseExpired();

        $bookings = $request->user()->bookings()
            ->with(['showtime.movie', 'showtime.studio.cinema'])
            ->whereIn('status', ['pending', 'paid', 'cancelled'])
            ->latest()
            ->get();

        return BookingResource::collection($bookings);
    }

    public function store(Request $request): BookingResource
    {
        $data = $request->validate([
            'showtime_id' => ['required', 'integer', 'exists:showtimes,id'],
            'seat_ids' => ['required', 'array', 'min:1', 'max:'.BookingService::MAX_SEATS],
            'seat_ids.*' => ['integer'],
        ]);

        $booking = $this->service->hold($request->user(), Showtime::findOrFail($data['showtime_id']), $data['seat_ids']);

        return new BookingResource($booking->load(['showtime.movie', 'showtime.studio.cinema']));
    }

    public function show(Request $request, Booking $booking): BookingResource
    {
        $this->authorizeOwner($request, $booking);

        return new BookingResource($booking->load(['showtime.movie', 'showtime.studio.cinema']));
    }

    public function pay(Request $request, Booking $booking): BookingResource
    {
        $this->authorizeOwner($request, $booking);
        $data = $request->validate([
            'method' => ['required', 'in:gopay,ovo,dana,qris,card'],
        ]);

        $booking = $this->service->pay($booking, $data['method']);

        return new BookingResource($booking->load(['showtime.movie', 'showtime.studio.cinema']));
    }

    public function cancel(Request $request, Booking $booking): BookingResource
    {
        $this->authorizeOwner($request, $booking);

        $booking = $this->service->cancel($booking);

        return new BookingResource($booking->load(['showtime.movie', 'showtime.studio.cinema']));
    }

    private function authorizeOwner(Request $request, Booking $booking): void
    {
        abort_if((int) $booking->user_id !== (int) $request->user()->id, 404);
    }
}
