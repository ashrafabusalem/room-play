<?php

namespace App\Events;

use Illuminate\Broadcasting\PrivateChannel;
use Illuminate\Contracts\Broadcasting\ShouldBroadcastNow;

class GroupMessageSent implements ShouldBroadcastNow
{
    public function __construct(public string $conversationId, public array $message, public array $recipients) {}
    public function broadcastOn(): array { return array_map(fn ($id) => new PrivateChannel('user.'.$id), $this->recipients); }
    public function broadcastAs(): string { return 'group.message'; }
    public function broadcastWith(): array { return ['conversation_id'=>$this->conversationId, 'message'=>$this->message]; }
}
