<?php

namespace Tests\Feature;

use App\Models\Room;
use App\Models\RoomSeat;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class RoomSeatMigrationTest extends TestCase
{
    use RefreshDatabase;

    public function test_old_room_gains_tenth_seat_without_moving_occupants(): void
    {
        $host = User::factory()->create();
        $room = Room::create(['host_user_id' => $host->id, 'name' => 'Old room', 'seat_count' => 9]);
        foreach (range(1, 9) as $position) {
            RoomSeat::create([
                'room_id' => $room->id,
                'position' => $position,
                'user_id' => $position === 1 ? $host->id : null,
            ]);
        }

        $migration = require database_path('migrations/2026_09_26_000003_expand_room_seats_to_ten.php');
        $migration->up();
        $migration->up(); // Safe if a deploy retries after interruption.

        $this->assertSame(10, $room->fresh()->seat_count);
        $this->assertDatabaseCount('room_seats', 10);
        $this->assertDatabaseHas('room_seats', ['room_id' => $room->id, 'position' => 1, 'user_id' => $host->id]);
        $this->assertDatabaseHas('room_seats', ['room_id' => $room->id, 'position' => 10, 'user_id' => null]);
    }
}
