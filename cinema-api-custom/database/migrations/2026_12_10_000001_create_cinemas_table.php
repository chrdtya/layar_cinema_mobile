<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('cinemas', function (Blueprint $table) {
            $table->id();
            $table->string('name');
            $table->string('city');
            $table->string('address');
            $table->timestamps();
        });

        Schema::create('studios', function (Blueprint $table) {
            $table->id();
            $table->foreignId('cinema_id')->constrained()->cascadeOnDelete();
            $table->string('name');
            $table->string('format')->default('2D'); // 2D, IMAX, Premiere
            $table->unsignedTinyInteger('rows');
            $table->unsignedTinyInteger('cols');
            $table->timestamps();
        });

        Schema::create('seats', function (Blueprint $table) {
            $table->id();
            $table->foreignId('studio_id')->constrained()->cascadeOnDelete();
            $table->string('row', 2);              // A, B, C ...
            $table->unsignedTinyInteger('number');  // 1..n, label = row + number
            $table->unsignedTinyInteger('col');     // grid column, leaves gaps for aisles
            $table->enum('type', ['regular', 'sweetbox'])->default('regular');
            $table->timestamps();
            $table->unique(['studio_id', 'row', 'number']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('seats');
        Schema::dropIfExists('studios');
        Schema::dropIfExists('cinemas');
    }
};
