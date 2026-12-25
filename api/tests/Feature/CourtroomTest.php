<?php

namespace Tests\Feature;

use App\Models\{Room, RoomMember, User};
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class CourtroomTest extends TestCase
{
    use RefreshDatabase;

    private function roles(array $people = []): array
    {
        return array_replace(array_fill_keys(array_values(Room::COURTROOM_ROLES), null), $people);
    }

    public function test_courtroom_supports_six_eight_and_ten_seats_and_discovery(): void
    {
        foreach ([6,8,10] as $count) {
            $owner = User::factory()->create();
            $room = $this->actingAs($owner,'sanctum')->postJson('/api/rooms', ['name'=>'Courtroom','language'=>'EN','room_type'=>'courtroom','seat_count'=>$count])
                ->assertCreated()->assertJsonPath('room.room_type','courtroom')->assertJsonCount($count,'room.seats')->json('room');
            $this->assertSame([], array_values(array_filter($room['seats'], fn ($seat)=>$seat['user'] !== null)));
            $this->assertSame($this->roles(), $room['courtroom']);
        }
        $owner = User::factory()->create();
        $this->actingAs($owner,'sanctum')->postJson('/api/rooms', ['name'=>'Too small','language'=>'EN','room_type'=>'courtroom','seat_count'=>4])
            ->assertUnprocessable()->assertJsonValidationErrors('seat_count');
        $this->getJson('/api/rooms?filter=courtroom')->assertOk()->assertJsonCount(3,'data');
    }

    public function test_managers_assign_unique_people_and_only_assignees_can_take_role_seats(): void
    {
        $people = User::factory()->count(8)->create()->all();
        [$owner,$judge,$lawyer1,$lawyer2,$defendant,$witness,$claimant,$outside] = $people;
        $id = $this->actingAs($owner,'sanctum')->postJson('/api/rooms',['name'=>'Courtroom','language'=>'EN','room_type'=>'courtroom','seat_count'=>8])
            ->assertCreated()->json('room.id');
        foreach ([$judge,$lawyer1,$lawyer2,$defendant,$witness,$claimant] as $person) {
            $this->actingAs($person,'sanctum')->postJson("/api/rooms/$id/join")->assertOk();
        }
        $roles = $this->roles(['judge'=>$judge->public_id,'lawyer_one'=>$lawyer1->public_id,'lawyer_two'=>$lawyer2->public_id,'defendant'=>$defendant->public_id,'witness'=>$witness->public_id,'claimant'=>$claimant->public_id]);
        $this->actingAs($judge,'sanctum')->patchJson("/api/rooms/$id/courtroom",['roles'=>$roles])->assertForbidden();
        $this->actingAs($owner,'sanctum')->patchJson("/api/rooms/$id/courtroom",['roles'=>$roles])
            ->assertOk()->assertJsonPath('room.courtroom.judge.id',$judge->public_id)->assertJsonPath('room.seats.0.user',null);
        $this->putJson("/api/rooms/$id/seats/1")->assertForbidden();
        $this->putJson("/api/rooms/$id/seats/6")->assertForbidden();
        foreach ([$judge,$lawyer1,$lawyer2,$defendant,$witness,$claimant] as $i=>$person) {
            $position = $i+1;
            $this->actingAs($person,'sanctum')->putJson("/api/rooms/$id/seats/$position")
                ->assertOk()->assertJsonPath("room.seats.$i.user.id", $person->public_id);
        }
        $this->actingAs($owner,'sanctum')->putJson("/api/rooms/$id/seats/7")->assertOk();
        $this->patchJson("/api/rooms/$id/courtroom",['roles'=>array_replace($roles,['witness'=>$judge->public_id])])->assertUnprocessable();
        $this->patchJson("/api/rooms/$id/courtroom",['roles'=>array_replace($roles,['witness'=>$outside->public_id])])->assertUnprocessable();
        $this->patchJson("/api/rooms/$id/moderators/{$lawyer1->public_id}",['moderator'=>true])->assertOk();
        $this->actingAs($lawyer1,'sanctum')->patchJson("/api/rooms/$id/courtroom",['roles'=>array_replace($roles,['judge'=>$owner->public_id])])
            ->assertOk()->assertJsonPath('room.seats.0.user',null)->assertJsonPath('room.member_count',7);
        // A courtroom title does not grant moderation privileges.
        $this->actingAs($judge,'sanctum')->patchJson("/api/rooms/$id/courtroom",['roles'=>$roles])->assertForbidden();
        $this->getJson("/api/rooms/$id")->assertJsonPath('data.courtroom.judge.id',$owner->public_id);
    }

    public function test_switching_type_expands_a_small_room_and_clears_role_assignments_on_exit(): void
    {
        $owner = User::factory()->create();
        $id = $this->actingAs($owner,'sanctum')->postJson('/api/rooms',['name'=>'Room','language'=>'EN','seat_count'=>4])->json('room.id');
        $this->putJson("/api/rooms/$id/seats/1")->assertOk();
        $settings = ['name'=>'Room','language'=>'EN','tag'=>'chatting','is_locked'=>false,'room_type'=>'courtroom'];
        $this->patchJson("/api/rooms/$id/settings",$settings)->assertOk()->assertJsonCount(6,'room.seats')
            ->assertJsonPath('room.seats.0.user',null)->assertJsonPath('room.member_count',1);
        $this->patchJson("/api/rooms/$id/settings",[...$settings,'seat_count'=>4])->assertUnprocessable();
        $this->patchJson("/api/rooms/$id/courtroom",['roles'=>$this->roles(['judge'=>$owner->public_id])])->assertOk();
        $this->patchJson("/api/rooms/$id/settings",[...$settings,'room_type'=>'normal'])->assertOk()->assertJsonPath('room.courtroom',null);
        $room = Room::where('public_id',$id)->firstOrFail();
        $this->assertNull($room->courtroom_roles);
        $this->patchJson("/api/rooms/$id/courtroom",['roles'=>$this->roles()])->assertConflict();
    }

    public function test_admin_can_convert_a_four_seat_room_to_courtroom_and_preserve_membership(): void
    {
        $owner = User::factory()->create();
        $id = $this->actingAs($owner,'sanctum')->postJson('/api/rooms',['name'=>'Room','language'=>'EN','seat_count'=>4])->json('room.id');
        $admin = User::factory()->create(['is_admin'=>true]);
        $this->actingAs($admin,'web')->put('/admin/rooms/'.$id.'/experience',['room_type'=>'courtroom'])->assertRedirect();
        $room = Room::where('public_id',$id)->firstOrFail();
        $this->assertSame('courtroom',$room->room_type);
        $this->assertSame(6,$room->seat_count);
        $this->assertSame(6,$room->seats()->count());
        $this->assertTrue(RoomMember::where(['room_id'=>$room->id,'user_id'=>$owner->id])->exists());
    }
}
