<?php

namespace App\Services;

use App\Models\Room;
use App\Models\RoomMember;
use App\Models\RoomSeat;

class RoomPresence
{
    /** Vacate abandoned seats without changing anyone's group or room membership. */
    public static function releaseStaleSeats(Room $room): bool
    {
        $staleUsers = RoomMember::where('room_id', $room->id)
            ->whereNotNull('last_seen_at')
            ->where('last_seen_at', '<', now()->subSeconds(90))
            ->select('user_id');

        return RoomSeat::where('room_id', $room->id)
            ->whereIn('user_id', $staleUsers)
            ->update(['user_id' => null, 'mic_muted' => true]) > 0;
    }
}
