<?php

namespace App\Events;

use App\Http\Resources\RoomResource;
use App\Models\Room;
use Illuminate\Broadcasting\PresenceChannel;
use Illuminate\Contracts\Broadcasting\ShouldBroadcastNow;

class RoomMusicChanged implements ShouldBroadcastNow
{
    public function __construct(public Room $room) {}
    public function broadcastOn(): array { return [new PresenceChannel('room.'.$this->room->public_id)]; }
    public function broadcastAs(): string { return 'room.music'; }
    public function broadcastWith(): array
    {
        return ['room_id'=>$this->room->public_id, 'music_revision'=>(int)$this->room->music_revision,
            'music'=>(new RoomResource($this->room))->musicPayload()];
    }
}
