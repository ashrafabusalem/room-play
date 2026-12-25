<?php
namespace Tests\Feature;

use App\Models\{Room, RoomMember, User};
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class GameInvitationTest extends TestCase
{
    use RefreshDatabase;
    public function test_room_members_can_invite_and_repeated_taps_are_deduplicated(): void
    {
        $users = User::factory()->count(3)->create();
        $room = Room::create(['name'=>'Invites','host_user_id'=>$users[0]->id]);
        foreach ($users->take(2) as $user) RoomMember::create(['room_id'=>$room->id,'user_id'=>$user->id]);
        $url = "/api/rooms/{$room->public_id}/game-invitations/{$users[1]->public_id}";
        $this->actingAs($users[0],'sanctum')->postJson($url,['game'=>'pool'])->assertOk();
        $this->postJson($url,['game'=>'pool'])->assertOk();
        $this->assertDatabaseCount('app_notifications',1);
        $this->actingAs($users[2],'sanctum')->postJson($url,['game'=>'pool'])->assertForbidden();
        $this->actingAs($users[0],'sanctum')->postJson($url,['game'=>'invalid'])->assertUnprocessable();
        $users[1]->blockedUsers()->attach($users[0]);
        $this->postJson($url,['game'=>'ludo'])->assertForbidden();
    }
}
