<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('movies', function (Blueprint $table) {
            $table->id();
            $table->string('title');
            $table->string('slug')->unique();
            $table->text('synopsis');
            $table->string('genre');
            $table->unsignedSmallInteger('duration'); // minutes
            $table->string('age_rating', 8);          // SU, 13+, 17+, 21+
            $table->decimal('rating', 3, 1)->default(0);
            $table->string('director');
            $table->string('cast');
            $table->string('language')->default('Indonesia');
            $table->string('poster_url')->nullable();
            $table->string('poster_color', 7)->default('#7C5CFF'); // fallback generated poster
            $table->enum('status', ['now_showing', 'coming_soon'])->default('now_showing');
            $table->date('release_date');
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('movies');
    }
};
