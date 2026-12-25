<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
return new class extends Migration {
    public function up(): void {
        Schema::create('room_challenges', function (Blueprint $table) {
            $table->id();
            $table->foreignId('room_id')->constrained()->cascadeOnDelete();
            $table->json('team_a'); $table->json('team_b');
            $table->unsignedBigInteger('score_a')->default(0); $table->unsignedBigInteger('score_b')->default(0);
            $table->timestamp('ends_at'); $table->timestamp('stopped_at')->nullable();
            $table->timestamps(); $table->index(['room_id','id']);
        });
    }
    public function down(): void { Schema::dropIfExists('room_challenges'); }
};
