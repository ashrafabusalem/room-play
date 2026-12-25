<?php

namespace App\Services;

use App\Events\RoomMessageSent;
use App\Models\Room;
use App\Models\RoomMember;
use App\Models\RoomMessage;
use App\Models\User;

class RoomActivity
{
    public function publish(Room $room, User $actor, string $event, array $data = []): void
    {
        $message = RoomMessage::create([
            'room_id' => $room->id, 'user_id' => $actor->id, 'type' => 'activity',
            'body' => $event, 'metadata' => [
                'event' => $event, 'actor_name' => $actor->name, 'room_name' => $room->name, ...$data,
            ],
        ])->load(['user', 'room']);
        try {
            broadcast(new RoomMessageSent($message));
        } catch (\Throwable $error) {
            // The persisted activity is also delivered by the room chat poll.
            // A realtime outage must not turn a saved favorite or invitation into a failed action.
            report($error);
        }
    }

    public function notifyManagers(Room $room, User $actor, string $type, array $data = []): void
    {
        $ids = RoomMember::where(['room_id' => $room->id, 'role' => 'moderator'])->pluck('user_id');
        $ids->push($room->host_user_id);
        foreach (User::whereIn('id', $ids->unique())->whereKeyNot($actor->id)->get() as $user) {
            app(InAppNotifier::class)->send($user, $type, $actor, [
                'room_id' => $room->public_id, 'room_name' => $room->name, ...$data,
            ]);
        }
    }
}
