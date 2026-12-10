<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Movie extends Model
{
    protected $fillable = [
        'title', 'slug', 'synopsis', 'genre', 'duration', 'age_rating', 'rating',
        'director', 'cast', 'language', 'poster_url', 'poster_color', 'status', 'release_date',
    ];

    protected function casts(): array
    {
        return [
            'release_date' => 'date',
            'rating' => 'float',
        ];
    }

    public function showtimes(): HasMany
    {
        return $this->hasMany(Showtime::class);
    }
}
