<?php

namespace App\Services;

use App\Models\Room;
use App\Models\RoomMember;
use App\Models\User;

class RoomPermissions
{
    public static function manageGames(Room $room, User $user): bool
    {
        return !$room->closed_at && ($room->host_user_id === $user->id ||
            RoomMember::where(['room_id' => $room->id, 'user_id' => $user->id, 'role' => 'moderator'])->exists());
    }
}
