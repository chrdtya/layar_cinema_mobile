<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class MovieResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'title' => $this->title,
            'slug' => $this->slug,
            'synopsis' => $this->synopsis,
            'genre' => $this->genre,
            'duration' => $this->duration,
            'age_rating' => $this->age_rating,
            'rating' => (float) $this->rating,
            'director' => $this->director,
            'cast' => $this->cast,
            'language' => $this->language,
            'poster_url' => $this->poster_url,
            'poster_color' => $this->poster_color,
            'status' => $this->status,
            'release_date' => $this->release_date?->toDateString(),
        ];
    }
}
