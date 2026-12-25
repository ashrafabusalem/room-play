<?php

namespace App\Events;

use App\Http\Resources\RoomResource;
use App\Models\Room;
use Illuminate\Broadcasting\InteractsWithSockets;
use Illuminate\Broadcasting\PresenceChannel;
use Illuminate\Contracts\Broadcasting\ShouldBroadcast;
use Illuminate\Foundation\Events\Dispatchable;
use Illuminate\Queue\SerializesModels;
use Illuminate\Http\Request;

class RoomStateChanged implements ShouldBroadcast
{
    use Dispatchable, InteractsWithSockets, SerializesModels;

    public function __construct(public Room $room) {}

    public function broadcastOn(): array
    {
        return [new PresenceChannel('room.'.$this->room->public_id)];
    }

    public function broadcastAs(): string { return 'room.updated'; }

    public function broadcastWith(): array
    {
        // A shared channel must not broadcast the acting user's membership,
        // pending-request state or private wallet to other occupants.
        $request = Request::create('/', 'GET');
        $request->setUserResolver(fn () => null);
        $room = (new RoomResource($this->room))->resolve($request);
        unset($room['is_group_member'], $room['group_join_request_status'],
            $room['group_join_request_pending'], $room['group_invitation_pending'],
            $room['group_join_request_count']);
        return ['room' => $room];
    }
}
