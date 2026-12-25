<?php

namespace App\Events;

use Illuminate\Broadcasting\InteractsWithSockets;
use Illuminate\Broadcasting\PrivateChannel;
use Illuminate\Contracts\Broadcasting\ShouldBroadcastNow;
use Illuminate\Foundation\Events\Dispatchable;

class RelationshipRequestArrived implements ShouldBroadcastNow
{
    use Dispatchable, InteractsWithSockets;

    public function __construct(public string $recipientPublicId, public int $relationshipId) {}

    public function broadcastOn(): array
    {
        return [new PrivateChannel('user.'.$this->recipientPublicId)];
    }

    public function broadcastAs(): string
    {
        return 'relationship.request';
    }

    public function broadcastWith(): array
    {
        return ['relationship_id' => $this->relationshipId];
    }
}
