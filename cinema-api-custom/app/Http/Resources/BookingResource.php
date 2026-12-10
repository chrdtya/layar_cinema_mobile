<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class BookingResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $showtime = $this->showtime;
        $studio = $showtime?->studio;

        return [
            'id' => $this->id,
            'code' => $this->code,
            'status' => $this->status,
            'seats' => $this->seat_labels,
            'seat_count' => count(array_filter(explode(', ', (string) $this->seat_labels))),
            'subtotal' => $this->subtotal,
            'service_fee' => $this->service_fee,
            'total' => $this->total,
            'payment_method' => $this->payment_method,
            'expires_at' => $this->expires_at?->toIso8601String(),
            'paid_at' => $this->paid_at?->toIso8601String(),
            'created_at' => $this->created_at?->toIso8601String(),
            'showtime' => $showtime ? [
                'id' => $showtime->id,
                'starts_at' => $showtime->starts_at->toIso8601String(),
                'studio' => $studio?->name,
                'format' => $studio?->format,
                'cinema' => $studio?->cinema?->name,
                'cinema_address' => $studio?->cinema?->address,
            ] : null,
            'movie' => $showtime?->movie ? new MovieResource($showtime->movie) : null,
        ];
    }
}
