<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('room_visits', function (Blueprint $table) {
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('room_id')->constrained()->cascadeOnDelete();
            $table->timestamp('last_entered_at', 6);
            $table->primary(['user_id', 'room_id']);
            $table->index(['user_id', 'last_entered_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('room_visits');
    }
};
