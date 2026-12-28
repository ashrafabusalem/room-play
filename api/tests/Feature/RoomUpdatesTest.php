<?php

namespace Tests\Feature;

use App\Models\{Gift, Room, RoomMember, RoomMessage, RoomSeat, User};
use App\Services\CoinLedger;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class RoomUpdatesTest extends TestCase
{
    use RefreshDatabase;

    private function room(): array
    {
        [$owner, $moderator, $guest] = User::factory()->count(3)->create()->all();
        $this->actingAs($owner);
        $id = $this->postJson('/api/rooms', ['name' => 'Friends room', 'language' => 'EN'])->assertCreated()->json('room.id');
        foreach ([$moderator, $guest] as $user) $this->actingAs($user)->postJson("/api/rooms/$id/join")->assertOk();
        $this->actingAs($owner)->patchJson("/api/rooms/$id/moderators/{$moderator->public_id}", ['moderator' => true])->assertOk();
        return [Room::where('public_id', $id)->firstOrFail(), $owner, $moderator, $guest];
    }

    public function test_instant_removal_allows_return_and_duration_cannot_exceed_one_day(): void
    {
        [$room, $owner, $moderator, $guest] = $this->room();
        $url = "/api/rooms/{$room->public_id}";
        $this->actingAs($guest)->putJson("$url/seats/2")->assertOk();
        $this->actingAs($moderator)->deleteJson("$url/members/{$guest->public_id}?duration_minutes=0")->assertOk();
        $this->assertDatabaseMissing('room_members', ['room_id' => $room->id, 'user_id' => $guest->id]);
        $this->assertDatabaseHas('room_seats', ['room_id' => $room->id, 'position' => 2, 'user_id' => null]);
        $this->actingAs($guest)->postJson("$url/join")->assertOk();
        $this->actingAs($owner)->deleteJson("$url/members/{$guest->public_id}?duration_minutes=1441")->assertUnprocessable();
        $this->postJson("$url/bans/{$guest->public_id}", ['duration_minutes' => 2000])->assertUnprocessable();
        $this->postJson("$url/bans/{$guest->public_id}")->assertOk();
        $this->actingAs($guest)->postJson("$url/join")->assertForbidden();
        $this->travel(24)->hours();
        $this->postJson("$url/join")->assertOk();
    }

    public function test_moderators_can_select_and_control_games_but_members_cannot(): void
    {
        [$room, $owner, $moderator, $guest] = $this->room();
        $url = "/api/rooms/{$room->public_id}";
        foreach (['pool', 'ludo', 'cards'] as $game) {
            $this->actingAs($guest)->postJson("$url/board-games/$game")->assertForbidden();
            $session = $this->actingAs($moderator)->postJson("$url/board-games/$game")->assertCreated()
                ->assertJsonPath('session.is_host', true)->json('session');
            $this->actingAs($guest)->getJson("$url/board-games/$game")->assertJsonPath('session.is_host', false);
            $this->actingAs($moderator)->postJson("/api/board-game-sessions/{$session['id']}/finish", ['version' => $session['version']])->assertOk();
        }
        foreach (['spy', 'truth-or-dare'] as $game) {
            $this->actingAs($guest)->postJson("$url/games/$game")->assertForbidden();
            $this->actingAs($moderator)->postJson("$url/games/$game")->assertCreated()->assertJsonPath('session.is_host', true);
            $this->actingAs($owner)->getJson("$url/games/$game")->assertOk()->assertJsonPath('session.is_host', true);
        }
        $this->actingAs($guest)->postJson("$url/game-requests", ['game' => 'pool'])->assertForbidden();
    }

    public function test_favorite_notifies_the_owner_and_posts_one_named_room_activity(): void
    {
        [$room, $owner, $moderator, $guest] = $this->room();
        $url = "/api/rooms/{$room->public_id}";
        $this->actingAs($guest)->putJson("$url/favorite")->assertOk();
        $this->putJson("$url/favorite")->assertOk();
        $this->assertDatabaseHas('app_notifications', ['user_id' => $owner->id, 'actor_id' => $guest->id, 'type' => 'room_favorited']);
        $this->assertSame(1, RoomMessage::where(['room_id' => $room->id, 'type' => 'activity'])->count());
        $this->getJson("$url/messages")->assertJsonPath('messages.0.activity.event', 'room_favorited')
            ->assertJsonPath('messages.0.activity.actor_name', $guest->name)->assertJsonPath('messages.0.activity.room_name', $room->name);
        $this->actingAs($owner)->getJson("$url/followers")->assertJsonPath('users.0.id', $guest->public_id);
    }

    public function test_membership_requests_notify_managers_and_invitation_decline_does_not_add_membership(): void
    {
        [$room, $owner, $moderator, $guest] = $this->room();
        $url = "/api/rooms/{$room->public_id}";
        $this->actingAs($guest)->postJson("$url/group-membership")->assertOk();
        $this->postJson("$url/group-membership")->assertOk();
        foreach ([$owner, $moderator] as $manager) {
            $this->assertDatabaseHas('app_notifications', ['user_id' => $manager->id, 'actor_id' => $guest->id, 'type' => 'room_membership_requested']);
        }
        $this->assertSame(1, RoomMessage::where('type', 'activity')->count());
        $this->actingAs($moderator)->postJson("$url/group-members/{$guest->public_id}")->assertOk();
        $this->assertDatabaseMissing('room_group_memberships', ['room_id' => $room->id, 'user_id' => $guest->id]);
        $this->assertDatabaseHas('app_notifications', ['user_id' => $guest->id, 'type' => 'room_membership_invited']);
        $this->actingAs($owner)->patchJson("$url/group-invitation", ['accept' => true])->assertNotFound();
        $this->actingAs($guest)->patchJson("$url/group-invitation", ['accept' => false])->assertOk()->assertJsonPath('room.is_group_member', false);
        $this->getJson('/api/room-membership-invitations')->assertJsonCount(0, 'invitations');
        $this->actingAs($moderator)->postJson("$url/group-members/{$guest->public_id}")->assertOk();
        $this->actingAs($guest)->patchJson("$url/group-invitation", ['accept' => true])->assertOk()->assertJsonPath('room.is_group_member', true);
        $this->assertDatabaseHas('app_notifications', ['user_id' => $owner->id, 'actor_id' => $guest->id, 'type' => 'room_membership_accepted']);
        $this->getJson("$url/messages")->assertJsonFragment(['event' => 'membership_accepted']);
    }

    public function test_animal_gifts_reach_the_catalogue_and_room_chat(): void
    {
        [$room, $owner, , $guest] = $this->room();
        app(CoinLedger::class)->post($owner, 3000, 'test', 'Test credit');
        $balance = 3000;
        foreach (['lion'=>400, 'whale'=>250, 'monkey'=>100, 'tiger'=>600, 'panther'=>700, 'eagle'=>800] as $key=>$price) {
            $gift = Gift::where('animation', $key)->firstOrFail();
            $this->actingAs($owner)->getJson('/api/gifts')
                ->assertJsonFragment(['animation'=>$key, 'price'=>$price]);
            $balance -= $price;
            $this->postJson("/api/rooms/{$room->public_id}/gifts/{$gift->id}", [
                'recipient_id'=>$guest->public_id, 'request_id'=>'animal-'.$key,
            ])->assertCreated()->assertJsonPath('balance', $balance)
              ->assertJsonPath('room_message.gift.animation', $key);
            $this->getJson("/api/rooms/{$room->public_id}/messages")
                ->assertJsonFragment(['animation'=>$key]);
        }
    }

    public function test_dragon_uses_the_admin_price_and_retains_animation_in_room_messages(): void
    {
        [$room, $owner, $moderator, $guest] = $this->room();
        $dragon = Gift::where('animation', 'dragon')->firstOrFail();
        $this->assertSame(500, $dragon->price);
        $dragon->update(['price' => 700]);
        app(CoinLedger::class)->post($owner, 1000, 'test', 'Test credit');
        $this->actingAs($owner)->getJson('/api/gifts')->assertJsonFragment(['animation' => 'dragon', 'price' => 700]);
        $this->postJson("/api/rooms/{$room->public_id}/gifts/{$dragon->id}", [
            'recipient_id' => $guest->public_id, 'request_id' => 'dragon-1',
        ])->assertCreated()->assertJsonPath('balance', 300)->assertJsonPath('recipient_balance', 700)
            ->assertJsonPath('room_message.gift.animation', 'dragon');
    }
}
