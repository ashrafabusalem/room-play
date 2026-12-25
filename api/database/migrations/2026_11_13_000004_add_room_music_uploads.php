<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('room_music_tracks', function (Blueprint $table) {
            $table->foreignId('room_id')->nullable()->constrained('rooms')->cascadeOnDelete();
            $table->foreignId('uploaded_by')->nullable()->constrained('users')->nullOnDelete();
        });
        Schema::create('room_music_uploads', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignId('room_id')->constrained()->cascadeOnDelete();
            $table->foreignId('uploaded_by')->nullable()->constrained('users')->nullOnDelete();
            $table->foreignId('track_id')->nullable()->constrained('room_music_tracks')->nullOnDelete();
            $table->string('title', 160);
            $table->string('artist', 160)->nullable();
            $table->string('source_path')->nullable();
            $table->string('status', 16)->default('queued');
            $table->string('error_code', 32)->nullable();
            $table->timestamps();
            $table->index(['room_id', 'created_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('room_music_uploads');
        Schema::table('room_music_tracks', function (Blueprint $table) {
            $table->dropConstrainedForeignId('room_id');
            $table->dropConstrainedForeignId('uploaded_by');
        });
    }
};
