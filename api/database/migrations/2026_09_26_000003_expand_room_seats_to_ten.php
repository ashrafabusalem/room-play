<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        // Preserve every existing occupant and lock. Only the extra position
        // is created for rooms that used the old nine-seat layout. Do not
        // alter the rooms table here: rebuilding it on SQLite would cascade
        // delete its existing room_seats. New Room models explicitly use 10.
        DB::table('rooms')->where('seat_count', 9)->orderBy('id')->chunkById(100, function ($rooms) {
            foreach ($rooms as $room) {
                DB::table('room_seats')->insertOrIgnore([
                    'room_id' => $room->id,
                    'position' => 10,
                    'is_locked' => false,
                    'mic_muted' => true,
                    'created_at' => now(),
                    'updated_at' => now(),
                ]);
                DB::table('rooms')->where('id', $room->id)->update(['seat_count' => 10]);
            }
        });
    }

    public function down(): void
    {
        // A user may occupy the new seat; silently removing it on rollback
        // would delete live room state. Leave the safe ten-seat schema in place.
    }
};
