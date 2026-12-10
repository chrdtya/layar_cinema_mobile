<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Seat extends Model
{
    protected $fillable = ['studio_id', 'row', 'number', 'col', 'type'];

    public function studio(): BelongsTo
    {
        return $this->belongsTo(Studio::class);
    }

    public function getLabelAttribute(): string
    {
        return $this->row.$this->number;
    }
}
