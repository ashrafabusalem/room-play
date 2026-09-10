<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('board_game_sessions', function (Blueprint $table) {
            $table->id();
            $table->uuid('public_id')->unique();
            $table->foreignId('room_id')->constrained()->cascadeOnDelete();
            $table->foreignId('host_user_id')->constrained('users')->restrictOnDelete();
            $table->string('game', 8);
            $table->string('status', 12)->default('lobby');
            $table->unsignedInteger('version')->default(0);
            $table->json('players');
            $table->json('state');
            $table->timestamps();
            $table->index(['room_id', 'game', 'id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('board_game_sessions');
    }
};
