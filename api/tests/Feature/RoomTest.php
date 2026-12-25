<?php

namespace Tests\Feature;

use App\Models\Room;
use App\Models\BoardGameSession;
use App\Models\AppNotification;
use App\Models\RoomMember;
use App\Models\RoomGroupMember;
use App\Models\RoomSeat;
use App\Models\RoomMessage;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class RoomTest extends TestCase
{
    use RefreshDatabase;

    public function test_room_effect_requires_membership_and_is_shared_in_chat(): void
    {
        [$room, $host] = $this->room();
        $outsider = User::factory()->create();
        $url = "/api/rooms/{$room->public_id}/effects";
        $this->postJson($url, ['effect' => 'hearts'])->assertUnauthorized();
        $this->actingAs($outsider, 'sanctum')->postJson($url, ['effect' => 'hearts'])->assertForbidden();
        $this->actingAs($host, 'sanctum')->postJson($url, ['effect' => 'unknown'])->assertUnprocessable();

        $this->postJson($url, ['effect' => 'hearts'])->assertCreated()
            ->assertJsonPath('message.type', 'effect')
            ->assertJsonPath('message.effect.id', 'hearts')
            ->assertJsonPath('message.effect.emoji', '💖');
        $this->assertDatabaseHas('room_messages', [
            'room_id' => $room->id,
            'user_id' => $host->id,
            'type' => 'effect',
        ]);
        $this->getJson("/api/rooms/{$room->public_id}/messages")->assertOk()
            ->assertJsonPath('messages.0.effect.id', 'hearts');
        $this->assertSame(1, RoomMessage::where('room_id', $room->id)->count());
        foreach (['fireworks' => '🎆', 'aurora' => '🌌', 'bubbles' => '🫧',
            'comets' => '☄️', 'spotlight' => '🔦', 'petals' => '🌸'] as $effect => $emoji) {
            $this->postJson($url, ['effect' => $effect])->assertCreated()
                ->assertJsonPath('message.effect.id', $effect)
                ->assertJsonPath('message.effect.emoji', $emoji);
        }
    }

    public function test_room_discovery_sections_filters_and_country_catalog(): void
    {
        $me = User::factory()->create();
        $other = User::factory()->create();
        $mine = Room::create(['host_user_id' => $me->id, 'name' => 'Mine', 'country_code' => 'JO']);
        $joined = Room::create(['host_user_id' => $other->id, 'name' => 'Joined', 'tag' => 'gaming', 'country_code' => 'JO']);
        $pk = Room::create(['host_user_id' => $other->id, 'name' => 'PK', 'country_code' => 'AE']);
        $closed = Room::create(['host_user_id' => $other->id, 'name' => 'Closed', 'country_code' => 'JO', 'closed_at' => now()]);
        RoomMember::create(['room_id' => $joined->id, 'user_id' => $me->id]);
        RoomGroupMember::create(['room_id' => $joined->id, 'user_id' => $me->id]);
        RoomMember::create(['room_id' => $pk->id, 'user_id' => $other->id]);
        BoardGameSession::create(['room_id' => $pk->id, 'host_user_id' => $other->id, 'game' => 'pool', 'status' => 'active']);

        $this->actingAs($me, 'sanctum')->getJson('/api/rooms?scope=mine')->assertOk()
            ->assertJsonCount(2, 'data')->assertJsonFragment(['name' => 'Mine'])
            ->assertJsonFragment(['name' => 'Joined'])->assertJsonMissing(['name' => 'PK'])
            ->assertJsonPath('data.0.id', $mine->public_id);
        $this->getJson('/api/rooms?filter=pk')->assertOk()->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $pk->public_id);
        $this->getJson('/api/rooms?filter=games')->assertOk()->assertJsonCount(2, 'data');
        $this->getJson('/api/rooms?filter=live')->assertOk()->assertJsonCount(2, 'data');
        RoomMember::where('room_id', $joined->id)->update(['last_seen_at' => now()->subMinutes(5)]);
        $this->getJson('/api/rooms?filter=live')->assertOk()->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.is_live', true);
        $this->getJson("/api/rooms/{$joined->public_id}")->assertOk()->assertJsonPath('data.is_live', true);
        $this->getJson('/api/rooms?filter=live')->assertOk()->assertJsonCount(2, 'data');
        $this->getJson('/api/rooms?country=JO')->assertOk()->assertJsonCount(2, 'data');
        $this->getJson('/api/rooms?country=XX')->assertUnprocessable();
        $countries = $this->getJson('/api/room-countries')->assertOk()->json('countries');
        $jordan = collect($countries)->firstWhere('code', 'JO');
        $this->assertSame(2, $jordan['room_count']);
        $this->assertSame('Jordan', $jordan['name_en']);
        $this->assertNotEmpty($jordan['name_ar']);
        $this->assertCount(244, $countries);
        $this->assertNotNull($closed);
        $this->assertNotNull($mine);
    }

    public function test_user_can_create_a_room_with_ten_server_owned_seats(): void
    {
        $host = User::factory()->create();

        $response = $this->actingAs($host, 'sanctum')->postJson('/api/rooms', [
            'name' => 'Chill & Talk', 'language' => 'EN', 'tag' => 'chatting',
        ])->assertCreated()->assertJsonPath('room.name', 'Chill & Talk')->assertJsonCount(10, 'room.seats');

        $room = Room::where('public_id', $response->json('room.id'))->firstOrFail();
        $this->assertDatabaseHas('room_members', ['room_id' => $room->id, 'user_id' => $host->id, 'role' => 'host']);
        $this->assertDatabaseHas('room_seats', ['room_id' => $room->id, 'position' => 1, 'user_id' => null]);
        $this->assertDatabaseHas('room_seats', ['room_id' => $room->id, 'position' => 10, 'user_id' => null]);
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

    public function test_host_can_force_mute_a_seat_but_ordinary_member_cannot(): void
    {
        [$room, $host] = $this->room();
        [$speaker, $other] = User::factory()->count(2)->create()->all();
        foreach ([$speaker, $other] as $user) {
            RoomMember::create(['room_id' => $room->id, 'user_id' => $user->id]);
        }
        RoomSeat::where('room_id', $room->id)->where('position', 2)
            ->update(['user_id' => $speaker->id, 'mic_muted' => false]);
        $url = "/api/rooms/{$room->public_id}/seats/2/mute";
        $this->actingAs($other)->patchJson($url)->assertForbidden();
        $this->actingAs($host)->patchJson($url)->assertOk()
            ->assertJsonPath('room.seats.1.user.id', $speaker->public_id)
            ->assertJsonPath('room.seats.1.mic_muted', true);
        $this->assertDatabaseHas('room_seats', [
            'room_id' => $room->id, 'position' => 2, 'mic_muted' => true,
        ]);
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

    public function test_removed_member_cannot_rejoin_for_one_day_but_can_enter_afterwards(): void
    {
        [$room, $host] = $this->room();
        $member = User::factory()->create();
        RoomMember::create(['room_id' => $room->id, 'user_id' => $member->id]);

        $this->actingAs($host, 'sanctum')
            ->deleteJson("/api/rooms/{$room->public_id}/members/{$member->public_id}")->assertOk();
        $this->getJson("/api/rooms/{$room->public_id}/bans")
            ->assertOk()->assertJsonPath('users.0.id', $member->public_id);
        $this->assertDatabaseHas('room_bans', ['room_id' => $room->id, 'user_id' => $member->id]);

        $this->actingAs($member, 'sanctum')
            ->postJson("/api/rooms/{$room->public_id}/join")->assertForbidden();
        $this->travel(23)->hours();
        $this->postJson("/api/rooms/{$room->public_id}/join")->assertForbidden();
        $this->travel(2)->hours();
        $this->postJson("/api/rooms/{$room->public_id}/join")->assertOk();
    }

    public function test_abandoned_seat_is_released_without_deleting_group_or_room_membership(): void
    {
        [$room, $host] = $this->room();
        $member = User::factory()->create();
        RoomMember::create(['room_id' => $room->id, 'user_id' => $member->id]);
        RoomSeat::where(['room_id' => $room->id, 'position' => 2])
            ->update(['user_id' => $member->id]);

        $this->travel(91)->seconds();
        $viewer = User::factory()->create();
        RoomMember::create(['room_id' => $room->id, 'user_id' => $viewer->id]);
        $this->actingAs($viewer, 'sanctum')->getJson("/api/rooms/{$room->public_id}")
            ->assertOk()->assertJsonPath('data.seats.1.user', null);
        $this->assertDatabaseHas('room_members', ['room_id' => $room->id, 'user_id' => $member->id]);
        $this->actingAs($member, 'sanctum')
            ->postJson("/api/rooms/{$room->public_id}/join", ['as_audience' => true])->assertOk();
        $this->putJson("/api/rooms/{$room->public_id}/seats/2")
            ->assertOk()->assertJsonPath('room.seats.1.user.id', $member->public_id);
    }

    public function test_room_entry_as_audience_releases_old_seat_for_host_and_member(): void
    {
        [$room, $host] = $this->room();
        $member = User::factory()->create();
        RoomMember::create(['room_id'=>$room->id, 'user_id'=>$member->id, 'role'=>'moderator']);
        RoomSeat::where('room_id',$room->id)->where('position',2)->update(['user_id'=>$member->id]);
        foreach ([$host,$member] as $user) {
            $response=$this->actingAs($user,'sanctum')->postJson("/api/rooms/{$room->public_id}/join",['as_audience'=>true])->assertOk();
            $this->assertFalse(collect($response->json('room.seats'))->contains(fn($s)=>($s['user']['id']??null)===$user->public_id));
            $this->assertTrue(collect($response->json('room.members'))->contains('id',$user->public_id));
        }
        $this->assertDatabaseHas('room_members',['room_id'=>$room->id,'user_id'=>$host->id,'role'=>'host']);
        $this->assertDatabaseHas('room_members',['room_id'=>$room->id,'user_id'=>$member->id,'role'=>'moderator']);
        $this->putJson("/api/rooms/{$room->public_id}/seats/2")->assertOk();
        // Game/membership checks do not reset a deliberately chosen seat.
        $this->postJson("/api/rooms/{$room->public_id}/join")->assertOk()->assertJsonPath('room.seats.1.user.id',$member->public_id);
    }

    public function test_leave_updates_detail_and_room_cards_from_three_to_two_and_host_can_leave(): void
    {
        [$room,$host]=$this->room();
        [$shaker,$zafer]=User::factory()->count(2)->create()->all();
        foreach([$shaker,$zafer] as $u) RoomMember::create(['room_id'=>$room->id,'user_id'=>$u->id]);
        RoomSeat::where('room_id',$room->id)->where('position',2)->update(['user_id'=>$shaker->id]);
        $this->actingAs($shaker,'sanctum')->deleteJson("/api/rooms/{$room->public_id}/leave")->assertOk()->assertJsonPath('room.member_count',2);
        $this->putJson("/api/rooms/{$room->public_id}/seats/3")->assertForbidden();
        $this->actingAs($zafer,'sanctum')->getJson("/api/rooms/{$room->public_id}")->assertOk()->assertJsonPath('data.member_count',2)->assertJsonMissing(['id'=>$shaker->public_id]);
        $this->getJson('/api/rooms')->assertOk()->assertJsonPath('data.0.member_count',2)->assertJsonMissing(['id'=>$shaker->public_id]);
        $this->actingAs($host,'sanctum')->deleteJson("/api/rooms/{$room->public_id}/leave")->assertOk()->assertJsonPath('room.member_count',1);
        $this->assertNull($room->fresh()->closed_at);
        $this->postJson("/api/rooms/{$room->public_id}/join",['as_audience'=>true])->assertOk()->assertJsonPath('room.member_count',2);
        $this->assertDatabaseHas('room_members',['room_id'=>$room->id,'user_id'=>$host->id,'role'=>'host']);
        $this->assertDatabaseHas('room_seats',['room_id'=>$room->id,'position'=>1,'user_id'=>null]);
    }

    public function test_existing_member_can_reenter_full_room_without_adding_members(): void
    {
        [$room,$host]=$this->room();
        $room->update(['max_members'=>1]);
        $this->actingAs($host,'sanctum')->postJson("/api/rooms/{$room->public_id}/join",['as_audience'=>true])->assertOk()->assertJsonPath('room.member_count',1);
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
