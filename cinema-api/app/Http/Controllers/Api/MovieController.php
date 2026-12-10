<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\MovieResource;
use App\Models\Movie;
use App\Models\Showtime;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Carbon;

class MovieController extends Controller
{
    public function index(Request $request): AnonymousResourceCollection
    {
        $request->validate([
            'status' => ['nullable', 'in:now_showing,coming_soon'],
            'q' => ['nullable', 'string', 'max:100'],
        ]);

        $movies = Movie::query()
            ->when($request->status, fn ($q, $s) => $q->where('status', $s))
            ->when($request->q, fn ($q, $term) => $q->where(function ($q) use ($term) {
                $q->where('title', 'like', "%{$term}%")->orWhere('genre', 'like', "%{$term}%");
            }))
            ->orderByDesc('rating')
            ->get();

        return MovieResource::collection($movies);
    }

    public function show(Movie $movie): MovieResource
    {
        return new MovieResource($movie);
    }

    /**
     * Showtimes for one movie on one date, grouped by cinema.
     * Also returns the dates (next 7 days) that have at least one show.
     */
    public function showtimes(Request $request, Movie $movie): JsonResponse
    {
        $request->validate(['date' => ['nullable', 'date_format:Y-m-d']]);
        $date = $request->date ? Carbon::parse($request->date) : today();

        $shows = Showtime::with(['studio' => fn ($q) => $q->withCount('seats'), 'studio.cinema'])
            ->withCount('bookingSeats')
            ->where('movie_id', $movie->id)
            ->whereDate('starts_at', $date)
            ->orderBy('starts_at')
            ->get();

        $groups = $shows->groupBy(fn ($s) => $s->studio->cinema_id)->map(function ($items) {
            $cinema = $items->first()->studio->cinema;

            return [
                'cinema' => ['id' => $cinema->id, 'name' => $cinema->name, 'address' => $cinema->address],
                'showtimes' => $items->map(function (Showtime $s) {
                    $capacity = (int) $s->studio->seats_count;

                    return [
                        'id' => $s->id,
                        'starts_at' => $s->starts_at->toIso8601String(),
                        'time' => $s->starts_at->format('H:i'),
                        'studio' => $s->studio->name,
                        'format' => $s->studio->format,
                        'price' => $s->price,
                        'available' => max(0, $capacity - $s->booking_seats_count),
                        'capacity' => $capacity,
                        'is_past' => $s->starts_at->isPast(),
                    ];
                })->values(),
            ];
        })->values();

        $dates = Showtime::where('movie_id', $movie->id)
            ->whereBetween('starts_at', [today(), today()->addDays(7)->endOfDay()])
            ->selectRaw('DATE(starts_at) as d')
            ->distinct()
            ->orderBy('d')
            ->pluck('d');

        return response()->json([
            'date' => $date->toDateString(),
            'available_dates' => $dates,
            'cinemas' => $groups,
        ]);
    }
}
