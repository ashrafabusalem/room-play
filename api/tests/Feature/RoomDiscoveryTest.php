<?php

namespace Tests\Feature;

use App\Models\{User, Room, RoomMember, FriendRequest, RoomBan};
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Cache;
use Tests\TestCase;

class RoomDiscoveryTest extends TestCase
{
    use RefreshDatabase;

    public function test_recent_rooms_record_successful_entries_once_and_are_private(): void
    {
        [$visitor, $owner, $other] = User::factory()->count(3)->create()->all();
        $first = Room::create(['host_user_id' => $owner->id, 'name' => 'First visit']);
        $next = Room::create(['host_user_id' => $owner->id, 'name' => 'Next visit']);
        $locked = Room::create(['host_user_id' => $owner->id, 'name' => 'Locked room', 'is_locked' => true]);
        $liked = Room::create(['host_user_id' => $owner->id, 'name' => 'Only liked']);
        $firstPath = "/api/rooms/{$first->public_id}";
        $nextPath = "/api/rooms/{$next->public_id}";

        $this->actingAs($visitor)->getJson($firstPath)->assertOk();
        $this->postJson("/api/rooms/{$locked->public_id}/join")->assertForbidden();
        $this->putJson("/api/rooms/{$liked->public_id}/favorite")->assertOk();
        $this->getJson('/api/rooms?scope=recent')->assertOk()->assertJsonCount(0, 'data');

        $this->postJson($firstPath.'/join')->assertOk();
        $this->deleteJson($firstPath.'/leave')->assertOk();
        $this->travel(1)->seconds();
        $this->postJson($nextPath.'/join')->assertOk();
        $this->getJson('/api/rooms?scope=recent')->assertOk()
            ->assertJsonPath('data.0.id', $next->public_id)
            ->assertJsonPath('data.1.id', $first->public_id)
            ->assertJsonCount(2, 'data');

        $this->travel(1)->seconds();
        $this->postJson($firstPath.'/join')->assertOk();
        $this->getJson('/api/rooms?scope=recent')->assertJsonPath('data.0.id', $first->public_id);
        $this->getJson('/api/rooms?scope=mine')->assertJsonCount(0, 'data');
        $this->assertDatabaseCount('room_visits', 2);
        $first->update(['closed_at' => now()]);
        $this->getJson('/api/rooms?scope=recent')->assertJsonCount(1, 'data');
        $this->actingAs($other)->getJson('/api/rooms?scope=recent')->assertOk()->assertJsonCount(0, 'data');
    }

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

    public function test_room_owner_sees_who_favorited_and_receives_one_notification_per_new_favorite(): void
    {
        $host = User::factory()->create();
        $visitor = User::factory()->create();
        $room = Room::create(['host_user_id' => $host->id, 'name' => 'Favorite room']);

        $this->actingAs($visitor)->putJson("/api/rooms/{$room->public_id}/favorite")->assertOk();
        $this->putJson("/api/rooms/{$room->public_id}/favorite")->assertOk();
        $this->assertDatabaseHas('app_notifications', [
            'user_id' => $host->id,
            'actor_id' => $visitor->id,
            'type' => 'room_favorited',
        ]);
        $this->assertDatabaseCount('app_notifications', 1);
        $this->getJson("/api/rooms/{$room->public_id}/followers")->assertForbidden();
        $this->actingAs($host)->getJson("/api/rooms/{$room->public_id}/followers")
            ->assertOk()->assertJsonPath('users.0.id', $visitor->public_id);
    }

    public function test_friend_presence_expires_and_locked_rooms_are_hidden(): void
    {
        $one = User::factory()->create();
        $two = User::factory()->create();
        FriendRequest::create(['requester_id'=>$one->id, 'addressee_id'=>$two->id, 'status'=>'accepted']);
        $room = Room::create(['host_user_id'=>$two->id, 'name'=>'Together']);
        RoomMember::create(['room_id'=>$room->id,'user_id'=>$two->id]);
        $this->actingAs($two)->postJson('/api/presence/heartbeat', [], ['X-RoomPlay-Presence' => 'foreground-v2'])->assertOk();
        $this->actingAs($one)->getJson('/api/friends')->assertJsonPath('friends.0.is_online', true)->assertJsonPath('friends.0.room_id', $room->public_id);
        $room->update(['is_locked'=>true]);
        $this->getJson('/api/friends')->assertJsonPath('friends.0.room_id', null);
        $room->update(['is_locked'=>false]);
        $this->travel(31)->seconds();
        $this->getJson('/api/friends')->assertJsonPath('friends.0.is_online', false)->assertJsonPath('friends.0.room_id', null);
        $this->actingAs($two)->getJson('/api/me', ['X-RoomPlay-Presence' => 'foreground-v2'])->assertOk();
        $this->actingAs($one)->getJson('/api/friends')->assertJsonPath('friends.0.is_online', false);
        $this->actingAs($two)->postJson('/api/presence/heartbeat', [], ['X-RoomPlay-Presence' => 'foreground-v2'])->assertOk();
        $this->actingAs($one)->getJson('/api/friends')->assertJsonPath('friends.0.is_online', true);
    }

    public function test_older_clients_still_report_activity_without_a_heartbeat(): void
    {
        $one = User::factory()->create();
        $two = User::factory()->create();
        FriendRequest::create(['requester_id' => $one->id, 'addressee_id' => $two->id, 'status' => 'accepted']);

        $this->actingAs($two)->getJson('/api/me')->assertOk();
        $this->actingAs($one)->getJson('/api/friends')->assertJsonPath('friends.0.is_online', true);
        $this->travel(46)->seconds();
        $this->getJson('/api/friends')->assertJsonPath('friends.0.is_online', false);
    }
}
