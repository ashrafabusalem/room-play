<?php

namespace Tests\Feature;

use App\Events\RoomStateChanged;
use App\Models\{CoinTransaction, Gift, Room, RoomMember, RoomSeat, User};
use App\Services\CoinLedger;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class RoomPolishTest extends TestCase
{
    use RefreshDatabase;

    public function test_preview_does_not_count_as_a_profile_visit_but_full_profile_does(): void
    {
        [$owner, $viewer] = User::factory()->count(2)->create()->all();
        $this->actingAs($viewer)->getJson("/api/profiles/{$owner->public_id}?preview=1")
            ->assertOk()->assertJsonPath('profile.id', $owner->public_id);
        $this->assertDatabaseCount('profile_visits', 0);
        $this->getJson("/api/profiles/{$owner->public_id}")->assertOk();
        $this->assertDatabaseCount('profile_visits', 1);
        $this->travel(1)->minutes();
        $stamp = \Illuminate\Support\Facades\DB::table('profile_visits')->value('viewed_at');
        $this->getJson("/api/profiles/{$owner->public_id}?preview=1")->assertOk();
        $this->assertSame($stamp, \Illuminate\Support\Facades\DB::table('profile_visits')->value('viewed_at'));
    }

    public function test_self_gift_debits_and_credits_once_leaving_the_balance_unchanged(): void
    {
        $user = User::factory()->create();
        $room = Room::create(['name' => 'My room', 'host_user_id' => $user->id]);
        RoomMember::create(['room_id' => $room->id, 'user_id' => $user->id]);
        $gift = Gift::create(['name_en' => 'Rose', 'name_ar' => 'وردة', 'emoji' => '🌹', 'price' => 10, 'is_active' => true]);
        app(CoinLedger::class)->post($user, 25, 'test', 'Test credit');
        $payload = ['recipient_id' => $user->public_id, 'request_id' => 'self-gift-one'];
        $url = "/api/rooms/{$room->public_id}/gifts/{$gift->id}";
        $this->actingAs($user)->postJson($url, $payload)->assertCreated()
            ->assertJsonPath('balance', 25)->assertJsonPath('recipient_balance', 25)
            ->assertJsonPath('room_message.gift.recipient_id', $user->public_id);
        $this->postJson($url, $payload)->assertOk()->assertJsonPath('balance', 25);
        $this->assertSame(25, $user->wallet()->value('balance'));
        $this->assertSame(1, CoinTransaction::where('type', 'gift_sent')->count());
        $this->assertSame(1, CoinTransaction::where('type', 'gift_received')->count());
        $this->assertDatabaseHas('coin_transactions', ['type'=>'gift_sent', 'amount'=>-10, 'balance_after'=>15]);
        $this->assertDatabaseHas('coin_transactions', ['type'=>'gift_received', 'amount'=>10, 'balance_after'=>25]);
        $this->assertDatabaseCount('room_gifts', 1);
        $this->assertDatabaseCount('room_messages', 1);
        $this->getJson("/api/profiles/{$user->public_id}")->assertJsonPath('profile.gifts.0.received_count', 1);
        $this->postJson($url, ['recipient_id' => $user->public_id, 'request_id' => 'self-gift-two'])->assertCreated()->assertJsonPath('balance', 25);
        app(CoinLedger::class)->post($user, -20, 'test', 'Test low balance');
        $this->postJson($url, ['recipient_id' => $user->public_id, 'request_id' => 'self-gift-three'])->assertUnprocessable();
        $this->assertDatabaseCount('room_gifts', 2);
        $this->assertSame(5, $user->wallet()->value('balance'));
    }

    public function test_mic_lock_stays_on_seat_and_unlocking_does_not_unmute(): void
    {
        [$owner, $member] = User::factory()->count(2)->create()->all();
        $room = Room::create(['name' => 'Locked mic', 'host_user_id' => $owner->id]);
        RoomMember::create(['room_id' => $room->id, 'user_id' => $owner->id, 'role' => 'host']);
        RoomMember::create(['room_id' => $room->id, 'user_id' => $member->id, 'last_seen_at' => now()]);
        RoomSeat::create(['room_id' => $room->id, 'position' => 1, 'user_id' => $member->id, 'mic_muted' => false]);
        RoomSeat::create(['room_id' => $room->id, 'position' => 2]);
        $lock = "/api/rooms/{$room->public_id}/members/{$member->public_id}/microphone-lock";
        $this->actingAs($owner)->patchJson($lock, ['locked' => true])->assertOk()
            ->assertJsonPath('room.seats.0.user.mic_locked', true)->assertJsonPath('room.seats.0.mic_muted', true);
        $this->actingAs($member)->patchJson("/api/rooms/{$room->public_id}/microphone", ['muted' => false])->assertForbidden();
        $this->putJson("/api/rooms/{$room->public_id}/seats/2")->assertOk()->assertJsonPath('room.seats.1.user.mic_locked', false);
        $this->patchJson("/api/rooms/{$room->public_id}/microphone", ['muted' => false])->assertOk();
        $this->putJson("/api/rooms/{$room->public_id}/seats/1")->assertOk();
        $this->actingAs($owner)->patchJson($lock, ['locked' => false])->assertOk()
            ->assertJsonPath('room.seats.0.mic_muted', true);
        $this->actingAs($member)->patchJson("/api/rooms/{$room->public_id}/microphone", ['muted' => false])->assertOk();
    }

    public function test_only_managers_can_lock_and_moderators_cannot_lock_the_owner(): void
    {
        [$owner, $moderator, $member] = User::factory()->count(3)->create()->all();
        $room = Room::create(['name' => 'Permissions', 'host_user_id' => $owner->id]);
        foreach ([[$owner, 'host'], [$moderator, 'moderator'], [$member, 'member']] as [$user, $role]) {
            RoomMember::create(['room_id' => $room->id, 'user_id' => $user->id, 'role' => $role]);
        }
        RoomSeat::create(['room_id'=>$room->id,'position'=>1,'user_id'=>$owner->id]);
        RoomSeat::create(['room_id'=>$room->id,'position'=>2,'user_id'=>$member->id]);
        $this->actingAs($member)->patchJson("/api/rooms/{$room->public_id}/members/{$owner->public_id}/microphone-lock", ['locked' => true])->assertForbidden();
        $this->actingAs($moderator)->patchJson("/api/rooms/{$room->public_id}/members/{$owner->public_id}/microphone-lock", ['locked' => true])->assertForbidden();
        $this->patchJson("/api/rooms/{$room->public_id}/members/{$member->public_id}/microphone-lock", ['locked' => true])->assertOk();
    }

    public function test_each_applicant_sees_only_their_own_request_and_decision(): void
    {
        [$owner, $first, $second] = User::factory()->count(3)->create()->all();
        $room = Room::create(['name' => 'Membership', 'host_user_id' => $owner->id]);
        $url = "/api/rooms/{$room->public_id}";
        $this->actingAs($first)->postJson("$url/group-membership")->assertOk()->assertJsonPath('room.group_join_request_status', 'pending');
        $this->actingAs($second)->getJson($url)->assertOk()->assertJsonPath('data.group_join_request_pending', false)->assertJsonPath('data.group_join_request_status', null);
        $this->actingAs($owner)->patchJson("$url/group-requests/{$first->public_id}", ['accept' => false])->assertOk();
        $this->actingAs($first)->getJson($url)->assertJsonPath('data.group_join_request_status', 'declined')->assertJsonPath('data.is_group_member', false);
        $this->postJson("$url/group-membership")->assertOk()->assertJsonPath('room.group_join_request_status', 'pending');
        $this->actingAs($owner)->patchJson("$url/group-requests/{$first->public_id}", ['accept' => true])->assertOk();
        $this->actingAs($first)->getJson($url)->assertJsonPath('data.group_join_request_status', 'accepted')->assertJsonPath('data.is_group_member', true);
        $this->actingAs($second)->getJson($url)->assertJsonPath('data.group_join_request_status', null)->assertJsonPath('data.is_group_member', false);
    }

    public function test_shared_broadcast_excludes_personal_membership_and_wallet_fields(): void
    {
        $owner = User::factory()->create();
        $room = Room::create(['name' => 'Private balance', 'host_user_id' => $owner->id]);
        RoomMember::create(['room_id' => $room->id, 'user_id' => $owner->id, 'role' => 'host']);
        app(CoinLedger::class)->post($owner, 100, 'test', 'Test credit');
        $this->actingAs($owner);
        $payload = (new RoomStateChanged($room))->broadcastWith()['room'];
        foreach (['is_group_member', 'group_join_request_status', 'group_join_request_pending', 'group_invitation_pending', 'group_join_request_count'] as $key) {
            $this->assertArrayNotHasKey($key, $payload);
        }
        $this->assertArrayNotHasKey('coins', $payload['host']);
        $this->assertArrayNotHasKey('coins', $payload['members'][0]);
    }
}
