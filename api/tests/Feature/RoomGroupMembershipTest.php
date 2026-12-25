<?php

namespace Tests\Feature;

use App\Models\Room;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class RoomGroupMembershipTest extends TestCase
{
    use RefreshDatabase;

    public function test_group_membership_is_separate_from_live_room_presence(): void
    {
        [$owner, $guest] = User::factory()->count(2)->create()->all();
        $this->actingAs($owner);
        $id = $this->postJson('/api/rooms', ['name' => 'Friends', 'language' => 'EN'])
            ->assertCreated()->assertJsonPath('room.is_group_member', true)
            ->assertJsonPath('room.group_member_count', 1)->json('room.id');

        $this->actingAs($guest);
        $this->postJson("/api/rooms/$id/join", ['as_audience' => true])
            ->assertOk()->assertJsonPath('room.member_count', 2)
            ->assertJsonPath('room.is_group_member', false);
        $this->getJson('/api/rooms?scope=mine')->assertJsonCount(0, 'data');
        $this->postJson("/api/rooms/$id/group-membership")->assertOk()
            ->assertJsonPath('room.is_group_member', false)
            ->assertJsonPath('room.group_join_request_pending', true)
            ->assertJsonPath('room.group_member_count', 1);
        $this->postJson("/api/rooms/$id/group-membership")->assertOk()
            ->assertJsonPath('room.group_member_count', 1);
        $this->actingAs($owner);
        $this->getJson("/api/rooms/$id/group-requests")->assertOk()->assertJsonCount(1, 'users');
        $this->patchJson("/api/rooms/$id/group-requests/{$guest->public_id}", ['accept' => true])->assertOk();
        $this->actingAs($guest);
        $this->getJson("/api/rooms/$id")->assertJsonPath('data.is_group_member', true);
        $this->getJson("/api/rooms/$id/group-members")
            ->assertOk()->assertJsonCount(2, 'members');

        $this->deleteJson("/api/rooms/$id/leave")->assertOk()
            ->assertJsonPath('room.member_count', 1)
            ->assertJsonPath('room.is_group_member', true);
        $this->getJson('/api/rooms?scope=mine')->assertJsonCount(1, 'data');
        $this->putJson("/api/rooms/$id/favorite")->assertOk();
        $this->deleteJson("/api/rooms/$id/group-membership")->assertOk()
            ->assertJsonPath('room.is_group_member', false)
            ->assertJsonPath('room.group_member_count', 1);
        $this->getJson('/api/rooms?scope=mine')->assertJsonCount(0, 'data');
        $this->getJson('/api/favorite-rooms')->assertJsonCount(1, 'data');
        $this->deleteJson("/api/rooms/$id/favorite")->assertOk();
        $this->getJson('/api/favorite-rooms')->assertJsonCount(0, 'data');

        $this->actingAs($owner)->deleteJson("/api/rooms/$id/group-membership")
            ->assertForbidden();
    }

    public function test_banned_users_cannot_join_group(): void
    {
        [$owner, $guest] = User::factory()->count(2)->create()->all();
        $room = Room::create(['host_user_id' => $owner->id, 'name' => 'Private']);
        $this->actingAs($owner);
        $this->postJson("/api/rooms/{$room->public_id}/bans/{$guest->public_id}")->assertOk();
        $this->actingAs($guest)
            ->postJson("/api/rooms/{$room->public_id}/group-membership")
            ->assertForbidden();
    }

    public function test_only_owner_or_moderator_can_review_join_requests(): void
    {
        [$owner, $guest, $stranger] = User::factory()->count(3)->create()->all();
        $this->actingAs($owner);
        $id = $this->postJson('/api/rooms', ['name' => 'Friends', 'language' => 'EN'])
            ->assertCreated()->json('room.id');
        $this->actingAs($guest)->postJson("/api/rooms/$id/group-membership")
            ->assertOk()->assertJsonPath('room.is_group_member', false);
        $this->actingAs($stranger)->getJson("/api/rooms/$id/group-requests")->assertForbidden();
        $this->patchJson("/api/rooms/$id/group-requests/{$guest->public_id}", ['accept' => true])->assertForbidden();
        $this->actingAs($owner)->patchJson("/api/rooms/$id/group-requests/{$guest->public_id}", ['accept' => false])->assertOk();
        $this->actingAs($guest)->getJson("/api/rooms/$id")
            ->assertJsonPath('data.is_group_member', false)
            ->assertJsonPath('data.group_join_request_pending', false);
    }

    public function test_moderator_can_approve_membership_without_granting_room_presence(): void
    {
        [$owner, $moderator, $guest] = User::factory()->count(3)->create()->all();
        $this->actingAs($owner);
        $id = $this->postJson('/api/rooms', ['name' => 'Friends', 'language' => 'EN'])
            ->assertCreated()->json('room.id');
        $this->actingAs($moderator)->postJson("/api/rooms/$id/join")->assertOk();
        $this->actingAs($owner)->patchJson("/api/rooms/$id/moderators/{$moderator->public_id}", ['moderator' => true])->assertOk();
        $this->actingAs($guest)->postJson("/api/rooms/$id/group-membership")->assertOk();
        $this->actingAs($moderator)->getJson("/api/rooms/$id/group-requests")
            ->assertOk()->assertJsonPath('users.0.id', $guest->public_id);
        $this->patchJson("/api/rooms/$id/group-requests/{$guest->public_id}", ['accept' => true])->assertOk();
        $this->actingAs($guest)->getJson("/api/rooms/$id")
            ->assertJsonPath('data.is_group_member', true)
            ->assertJsonPath('data.member_count', 2);
    }

    public function test_owner_invites_a_visitor_and_membership_requires_the_visitors_acceptance(): void
    {
        [$owner, $guest, $outsider] = User::factory()->count(3)->create()->all();
        $this->actingAs($owner);
        $id = $this->postJson('/api/rooms', ['name' => 'Friends', 'language' => 'EN'])
            ->assertCreated()->json('room.id');

        $this->postJson("/api/rooms/$id/group-members/{$outsider->public_id}")->assertStatus(422);
        $this->actingAs($guest)->postJson("/api/rooms/$id/join")->assertOk()
            ->assertJsonPath('room.is_group_member', false);
        $this->postJson("/api/rooms/$id/group-members/{$guest->public_id}")->assertForbidden();

        $this->actingAs($owner)->postJson("/api/rooms/$id/group-members/{$guest->public_id}")
            ->assertOk()->assertJsonPath('room.group_member_count', 1);
        $this->postJson("/api/rooms/$id/group-members/{$guest->public_id}")
            ->assertOk()->assertJsonPath('room.group_member_count', 1);
        $this->actingAs($guest)->getJson('/api/room-membership-invitations')->assertOk()
            ->assertJsonCount(1, 'invitations')->assertJsonPath('invitations.0.room_id', $id);
        $this->patchJson("/api/rooms/$id/group-invitation", ['accept' => true])
            ->assertOk()->assertJsonPath('room.is_group_member', true);

        $this->actingAs($guest)->deleteJson("/api/rooms/$id/leave")
            ->assertOk()->assertJsonPath('room.is_group_member', true)
            ->assertJsonPath('room.member_count', 1);
        $this->getJson('/api/rooms?scope=mine')->assertJsonCount(1, 'data');
        $this->postJson("/api/rooms/$id/join")->assertJsonPath('room.is_group_member', true);
    }

    public function test_moderator_can_add_a_visitor_and_resolve_their_pending_request(): void
    {
        [$owner, $moderator, $guest] = User::factory()->count(3)->create()->all();
        $this->actingAs($owner);
        $id = $this->postJson('/api/rooms', ['name' => 'Friends', 'language' => 'EN'])
            ->assertCreated()->json('room.id');
        $this->actingAs($moderator)->postJson("/api/rooms/$id/join")->assertOk();
        $this->actingAs($owner)->patchJson("/api/rooms/$id/moderators/{$moderator->public_id}", ['moderator' => true])->assertOk();
        $this->actingAs($guest)->postJson("/api/rooms/$id/join")->assertOk();
        $this->postJson("/api/rooms/$id/group-membership")->assertJsonPath('room.group_join_request_pending', true);
        $this->actingAs($moderator)->postJson("/api/rooms/$id/group-members/{$guest->public_id}")
            ->assertOk()->assertJsonPath('room.group_member_count', 1);
        $this->getJson("/api/rooms/$id/group-requests")->assertJsonCount(0, 'users');
        $this->actingAs($guest)->getJson("/api/rooms/$id")
            ->assertJsonPath('data.is_group_member', false)
            ->assertJsonPath('data.group_invitation_pending', true);
        $this->patchJson("/api/rooms/$id/group-invitation", ['accept' => true])->assertOk();
        $this->getJson("/api/rooms/$id")
            ->assertJsonPath('data.is_group_member', true)
            ->assertJsonPath('data.group_join_request_pending', false);
    }
}
