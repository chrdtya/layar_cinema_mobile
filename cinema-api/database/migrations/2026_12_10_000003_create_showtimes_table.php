<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('showtimes', function (Blueprint $table) {
            $table->id();
            $table->foreignId('movie_id')->constrained()->cascadeOnDelete();
            $table->foreignId('studio_id')->constrained()->cascadeOnDelete();
            $table->dateTime('starts_at');
            $table->unsignedInteger('price');           // regular seat, in rupiah
            $table->unsignedInteger('sweetbox_price');  // per seat
            $table->timestamps();
            $table->index(['movie_id', 'starts_at']);
            $table->unique(['studio_id', 'starts_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('showtimes');
    }
};
