<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('room_music_tracks', function (Blueprint $table) {
            $table->id();
            $table->string('title_en', 160);
            $table->string('title_ar', 160);
            $table->string('artist', 160)->nullable();
            $table->string('file_path');
            $table->boolean('is_active')->default(true);
            $table->unsignedInteger('sort_order')->default(0);
            $table->timestamps();
        });

        Schema::table('rooms', function (Blueprint $table) {
            $table->string('music_source', 16)->nullable();
            $table->unsignedBigInteger('music_track_id')->nullable();
            $table->string('music_video_id', 11)->nullable();
            $table->boolean('music_playing')->default(false);
            $table->unsignedBigInteger('music_position_ms')->default(0);
            $table->unsignedBigInteger('music_revision')->default(0);
            $table->timestamp('music_changed_at', 3)->nullable();
        });
    }

    public function down(): void
    {
        Schema::table('rooms', function (Blueprint $table) {
            $table->dropColumn([
                'music_source', 'music_track_id', 'music_video_id',
                'music_playing', 'music_position_ms', 'music_revision', 'music_changed_at',
            ]);
        });
        Schema::dropIfExists('room_music_tracks');
    }
};
