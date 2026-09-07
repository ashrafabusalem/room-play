<?php

namespace Tests\Feature;

use App\Models\Room;
use App\Models\AppNotification;
use App\Models\RoomMember;
use App\Models\RoomSeat;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class RoomTest extends TestCase
{
    use RefreshDatabase;

    public function test_user_can_create_a_room_with_nine_server_owned_seats(): void
    {
        $host = User::factory()->create();

        $response = $this->actingAs($host, 'sanctum')->postJson('/api/rooms', [
            'name' => 'Chill & Talk', 'language' => 'EN', 'tag' => 'chatting',
        ])->assertCreated()->assertJsonPath('room.name', 'Chill & Talk')->assertJsonCount(9, 'room.seats');

        $room = Room::where('public_id', $response->json('room.id'))->firstOrFail();
        $this->assertDatabaseHas('room_members', ['room_id' => $room->id, 'user_id' => $host->id, 'role' => 'host']);
        $this->assertDatabaseHas('room_seats', ['room_id' => $room->id, 'position' => 1, 'user_id' => null]);
    }

    public function test_member_must_join_before_taking_a_seat(): void
    {
        [$room, $host] = $this->room();
        $user = User::factory()->create();

        $this->actingAs($user, 'sanctum')->putJson("/api/rooms/{$room->public_id}/seats/2")
            ->assertForbidden();

        $this->postJson("/api/rooms/{$room->public_id}/join")->assertOk();
        $this->putJson("/api/rooms/{$room->public_id}/seats/2")
            ->assertOk()->assertJsonPath('room.seats.1.user.id', $user->public_id);
    }

    public function test_two_users_cannot_occupy_the_same_seat(): void
    {
        [$room] = $this->room();
        $first = User::factory()->create();
        $second = User::factory()->create();
        foreach ([$first, $second] as $user) {
            RoomMember::create(['room_id' => $room->id, 'user_id' => $user->id]);
        }

        $this->actingAs($first, 'sanctum')->putJson("/api/rooms/{$room->public_id}/seats/2")->assertOk();
        $this->actingAs($second, 'sanctum')->putJson("/api/rooms/{$room->public_id}/seats/2")->assertConflict();

        $this->assertSame($first->id, RoomSeat::where('room_id', $room->id)->where('position', 2)->value('user_id'));
    }

    public function test_member_can_move_seats_and_toggle_microphone(): void
    {
        [$room] = $this->room();
        $user = User::factory()->create();
        RoomMember::create(['room_id' => $room->id, 'user_id' => $user->id]);

        $first = $this->actingAs($user, 'sanctum')->putJson("/api/rooms/{$room->public_id}/seats/2")->assertOk();
        $second = $this->putJson("/api/rooms/{$room->public_id}/seats/3")->assertOk();
        $third = $this->patchJson("/api/rooms/{$room->public_id}/microphone", ['muted' => false])->assertOk();

        $this->assertGreaterThan($second->json('room.state_version'), $third->json('room.state_version'));
        $this->assertGreaterThan($first->json('room.state_version'), $second->json('room.state_version'));

        $this->assertDatabaseHas('room_seats', ['room_id' => $room->id, 'position' => 2, 'user_id' => null]);
        $this->assertDatabaseHas('room_seats', ['room_id' => $room->id, 'position' => 3, 'user_id' => $user->id, 'mic_muted' => false]);
    }

    public function test_leaving_room_releases_seat_and_membership(): void
    {
        [$room] = $this->room();
        $user = User::factory()->create();
        RoomMember::create(['room_id' => $room->id, 'user_id' => $user->id]);
        RoomSeat::where('room_id', $room->id)->where('position', 2)->update(['user_id' => $user->id]);

        $this->actingAs($user, 'sanctum')->deleteJson("/api/rooms/{$room->public_id}/leave")->assertOk();
        $this->assertDatabaseMissing('room_members', ['room_id' => $room->id, 'user_id' => $user->id]);
        $this->assertDatabaseHas('room_seats', ['room_id' => $room->id, 'position' => 2, 'user_id' => null]);
    }

    public function test_room_routes_require_authentication(): void
    {
        $this->getJson('/api/rooms')->assertUnauthorized();
        $this->postJson('/api/broadcasting/auth')->assertUnauthorized();
    }

    public function test_room_members_can_send_and_read_persistent_messages(): void
    {
        [$room, $host] = $this->room();

        $this->actingAs($host, 'sanctum')->postJson("/api/rooms/{$room->public_id}/messages", [
            'text' => 'Hello room',
        ])->assertCreated()->assertJsonPath('message.text', 'Hello room')
            ->assertJsonPath('message.sender.id', $host->public_id);

        $this->getJson("/api/rooms/{$room->public_id}/messages")
            ->assertOk()->assertJsonCount(1, 'messages')
            ->assertJsonPath('messages.0.text', 'Hello room');
    }

    public function test_room_messages_notify_the_host_and_mentioned_members(): void
    {
        [$room, $host] = $this->room();
        $sender = User::factory()->create(['name' => 'Sender']);
        $mentioned = User::factory()->create(['name' => 'Mentioned User']);
        RoomMember::create(['room_id' => $room->id, 'user_id' => $sender->id]);
        RoomMember::create(['room_id' => $room->id, 'user_id' => $mentioned->id]);

        $this->actingAs($sender, 'sanctum')->postJson("/api/rooms/{$room->public_id}/messages", [
            'text' => 'Hello @Mentioned User',
        ])->assertCreated();

        $this->assertDatabaseHas('app_notifications', [
            'user_id' => $host->id,
            'actor_id' => $sender->id,
            'type' => 'room_message',
        ]);
        $this->assertDatabaseHas('app_notifications', [
            'user_id' => $mentioned->id,
            'actor_id' => $sender->id,
            'type' => 'room_mention',
        ]);
        $this->assertSame(2, AppNotification::count());
    }

    public function test_non_members_cannot_read_or_send_room_messages(): void
    {
        [$room] = $this->room();
        $outsider = User::factory()->create();
        $this->actingAs($outsider, 'sanctum')
            ->getJson("/api/rooms/{$room->public_id}/messages")->assertForbidden();
        $this->postJson("/api/rooms/{$room->public_id}/messages", ['text' => 'Nope'])
            ->assertForbidden();
    }

    public function test_only_host_can_lock_seats_and_remove_members(): void
    {
        [$room, $host] = $this->room();
        $member = User::factory()->create();
        RoomMember::create(['room_id' => $room->id, 'user_id' => $member->id]);
        RoomSeat::where(['room_id' => $room->id, 'position' => 2])->update(['user_id' => $member->id]);

        $this->actingAs($member, 'sanctum')->patchJson("/api/rooms/{$room->public_id}/seats/3/lock", ['locked' => true])->assertForbidden();
        $this->actingAs($host, 'sanctum')->patchJson("/api/rooms/{$room->public_id}/seats/3/lock", ['locked' => true])->assertOk()->assertJsonPath('room.seats.2.is_locked', true);
        $this->deleteJson("/api/rooms/{$room->public_id}/members/{$member->public_id}")->assertOk();
        $this->assertDatabaseMissing('room_members', ['room_id' => $room->id, 'user_id' => $member->id]);
        $this->assertDatabaseHas('room_seats', ['room_id' => $room->id, 'position' => 2, 'user_id' => null]);
    }

    public function test_host_can_promote_a_moderator_with_limited_room_controls(): void
    {
        [$room, $host] = $this->room();
        $moderator = User::factory()->create();
        $member = User::factory()->create();
        RoomMember::create(['room_id' => $room->id, 'user_id' => $moderator->id]);
        RoomMember::create(['room_id' => $room->id, 'user_id' => $member->id]);

        $this->actingAs($host, 'sanctum')->patchJson("/api/rooms/{$room->public_id}/moderators/{$moderator->public_id}", ['moderator' => true])
            ->assertOk()->assertJsonPath('room.members.1.is_moderator', true);
        $this->actingAs($moderator, 'sanctum')->patchJson("/api/rooms/{$room->public_id}/seats/3/lock", ['locked' => true])->assertOk();
        $this->deleteJson("/api/rooms/{$room->public_id}/members/{$member->public_id}")->assertOk();
        $this->patchJson("/api/rooms/{$room->public_id}/moderators/{$member->public_id}", ['moderator' => true])->assertForbidden();
        $this->deleteJson("/api/rooms/{$room->public_id}")->assertForbidden();
    }

    public function test_other_members_cannot_see_a_users_gold_balance(): void
    {
        [$room, $host] = $this->room();
        $member = User::factory()->create();
        RoomMember::create(['room_id' => $room->id, 'user_id' => $member->id]);

        $response = $this->actingAs($member, 'sanctum')->getJson("/api/rooms/{$room->public_id}")->assertOk();
        $this->assertArrayNotHasKey('coins', $response->json('data.host'));
    }

    public function test_only_host_can_update_and_close_room(): void
    {
        [$room, $host] = $this->room();
        $member = User::factory()->create();
        RoomMember::create(['room_id' => $room->id, 'user_id' => $member->id]);
        $settings = ['name' => 'New name', 'language' => 'AR', 'tag' => 'gaming', 'is_locked' => true];
        $this->actingAs($member, 'sanctum')->patchJson("/api/rooms/{$room->public_id}/settings", $settings)->assertForbidden();
        $this->actingAs($host, 'sanctum')->patchJson("/api/rooms/{$room->public_id}/settings", $settings)->assertOk()->assertJsonPath('room.name', 'New name')->assertJsonPath('room.is_locked', true);
        $this->deleteJson("/api/rooms/{$room->public_id}")->assertOk()->assertJsonPath('room.is_closed', true);
        $this->assertNotNull($room->refresh()->closed_at);
    }

    public function test_host_can_ban_and_unban_a_member(): void
    {
        [$room, $host] = $this->room();
        $member = User::factory()->create();
        RoomMember::create(['room_id' => $room->id, 'user_id' => $member->id]);
        $this->actingAs($host, 'sanctum')->postJson("/api/rooms/{$room->public_id}/bans/{$member->public_id}")->assertOk();
        $this->actingAs($member, 'sanctum')->postJson("/api/rooms/{$room->public_id}/join")->assertForbidden();
        $this->actingAs($host, 'sanctum')->getJson("/api/rooms/{$room->public_id}/bans")->assertOk()->assertJsonPath('users.0.id', $member->public_id);
        $this->deleteJson("/api/rooms/{$room->public_id}/bans/{$member->public_id}")->assertOk();
        $this->actingAs($member, 'sanctum')->postJson("/api/rooms/{$room->public_id}/join")->assertOk();
    }

    private function room(): array
    {
        $host = User::factory()->create();
        $room = Room::create(['host_user_id' => $host->id, 'name' => 'Room', 'language' => 'EN']);
        RoomMember::create(['room_id' => $room->id, 'user_id' => $host->id, 'role' => 'host']);
        foreach (range(1, 9) as $position) {
            RoomSeat::create(['room_id' => $room->id, 'position' => $position, 'user_id' => $position === 1 ? $host->id : null]);
        }

        return [$room, $host];
    }
}
