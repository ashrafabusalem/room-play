<?php

namespace Tests\Feature;

use App\Models\{User, Room, RoomMember, FriendRequest, RoomBan};
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Cache;
use Tests\TestCase;

class RoomDiscoveryTest extends TestCase
{
    use RefreshDatabase;

    public function test_favorites_are_private_idempotent_and_exclude_closed_rooms(): void
    {
        $one = User::factory()->create();
        $two = User::factory()->create();
        $room = Room::create(['host_user_id' => $two->id, 'name' => 'Favourite']);
        $url = "/api/rooms/{$room->public_id}/favorite";
        $this->actingAs($one)->putJson($url)->assertOk();
        $this->putJson($url)->assertOk();
        $this->assertDatabaseCount('room_favorites', 1);
        $this->getJson('/api/favorite-rooms')->assertJsonPath('data.0.id', $room->public_id);
        $this->actingAs($two)->getJson('/api/favorite-rooms')->assertJsonCount(0, 'data');
        $room->update(['closed_at' => now()]);
        $this->actingAs($one)->getJson('/api/favorite-rooms')->assertJsonCount(0, 'data');
        $this->putJson($url)->assertNotFound();
        $this->deleteJson($url)->assertOk();
        $this->assertDatabaseCount('room_favorites', 0);
    }

    public function test_friend_presence_expires_and_locked_rooms_are_hidden(): void
    {
        $one = User::factory()->create();
        $two = User::factory()->create();
        FriendRequest::create(['requester_id'=>$one->id, 'addressee_id'=>$two->id, 'status'=>'accepted']);
        $room = Room::create(['host_user_id'=>$two->id, 'name'=>'Together']);
        RoomMember::create(['room_id'=>$room->id,'user_id'=>$two->id]);
        $this->actingAs($two)->getJson('/api/me')->assertOk();
        $this->actingAs($one)->getJson('/api/friends')->assertJsonPath('friends.0.is_online', true)->assertJsonPath('friends.0.room_id', $room->public_id);
        $room->update(['is_locked'=>true]);
        $this->getJson('/api/friends')->assertJsonPath('friends.0.room_id', null);
        $room->update(['is_locked'=>false]);
        $this->travel(46)->seconds();
        $this->getJson('/api/friends')->assertJsonPath('friends.0.is_online', false)->assertJsonPath('friends.0.room_id', null);
    }
}
