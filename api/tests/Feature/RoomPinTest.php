<?php

namespace Tests\Feature;

use App\Models\Room;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class RoomPinTest extends TestCase
{
    use RefreshDatabase;

    public function test_pin_is_optional_hashed_and_required_for_new_visitors_only(): void
    {
        [$owner, $guest] = User::factory()->count(2)->create()->all();
        $this->actingAs($owner);
        $id = $this->postJson('/api/rooms', ['name' => 'PIN room', 'language' => 'EN'])
            ->assertCreated()->assertJsonPath('room.requires_pin', false)->json('room.id');
        $this->patchJson("/api/rooms/$id/pin", ['pin' => '012345'])
            ->assertOk()->assertJsonPath('room.requires_pin', true)
            ->assertDontSee('012345');
        $room = Room::where('public_id', $id)->firstOrFail();
        $this->assertTrue(Hash::check('012345', $room->pin_hash));
        $this->assertNotSame('012345', $room->pin_hash);
        $this->getJson("/api/rooms/$id")->assertJsonPath('data.requires_pin', true)
            ->assertDontSee('pin_hash')->assertDontSee('012345');
        $this->getJson('/api/rooms')->assertDontSee('pin_hash')->assertDontSee('012345');

        $this->actingAs($guest);
        $this->postJson("/api/rooms/$id/join")->assertUnprocessable()->assertJsonValidationErrors('pin');
        $this->postJson("/api/rooms/$id/join", ['pin' => '999999'])
            ->assertUnprocessable()->assertJsonValidationErrors('pin');
        $this->getJson("/api/rooms/$id")->assertJsonPath('data.member_count', 1);
        $this->postJson("/api/rooms/$id/join", ['pin' => '012345'])
            ->assertOk()->assertJsonPath('room.member_count', 2);
        $this->postJson("/api/rooms/$id/join")->assertOk(); // Reconnect an active occupant.
        $this->deleteJson("/api/rooms/$id/leave")->assertOk();
        $this->postJson("/api/rooms/$id/join")->assertUnprocessable()->assertJsonValidationErrors('pin');
        $this->postJson("/api/rooms/$id/join", ['pin' => '012345'])->assertOk();
    }

    public function test_only_owner_or_moderator_can_change_or_remove_pin(): void
    {
        [$owner, $moderator, $guest] = User::factory()->count(3)->create()->all();
        $this->actingAs($owner);
        $id = $this->postJson('/api/rooms', ['name' => 'PIN room', 'language' => 'EN'])
            ->assertCreated()->json('room.id');
        $this->patchJson("/api/rooms/$id/pin", ['pin' => '1234'])->assertUnprocessable();
        $this->patchJson("/api/rooms/$id/pin", ['pin' => '123456'])->assertOk();
        $this->actingAs($moderator)->postJson("/api/rooms/$id/join", ['pin' => '123456'])->assertOk();
        $this->actingAs($guest)->postJson("/api/rooms/$id/join", ['pin' => '123456'])->assertOk();
        $this->patchJson("/api/rooms/$id/pin", ['pin' => '999999'])->assertForbidden();
        $this->actingAs($owner)->patchJson("/api/rooms/$id/moderators/{$moderator->public_id}", ['moderator' => true])->assertOk();
        $this->actingAs($moderator)->patchJson("/api/rooms/$id/pin", ['pin' => '654321'])
            ->assertOk()->assertJsonPath('room.requires_pin', true);
        $this->actingAs($guest)->deleteJson("/api/rooms/$id/leave")->assertOk();
        $this->postJson("/api/rooms/$id/join", ['pin' => '123456'])->assertUnprocessable();
        $this->postJson("/api/rooms/$id/join", ['pin' => '654321'])->assertOk();
        $this->actingAs($moderator)->patchJson("/api/rooms/$id/pin", ['pin' => null])
            ->assertOk()->assertJsonPath('room.requires_pin', false);
        $this->actingAs($guest)->deleteJson("/api/rooms/$id/leave")->assertOk();
        $this->postJson("/api/rooms/$id/join")->assertOk();
    }

    public function test_wrong_pin_attempts_are_limited_per_user_and_room(): void
    {
        [$owner, $guest] = User::factory()->count(2)->create()->all();
        $this->actingAs($owner);
        $id = $this->postJson('/api/rooms', ['name' => 'PIN room', 'language' => 'EN'])
            ->assertCreated()->json('room.id');
        $this->patchJson("/api/rooms/$id/pin", ['pin' => '123456'])->assertOk();
        $this->actingAs($guest);
        for ($i = 0; $i < 5; $i++) {
            $this->postJson("/api/rooms/$id/join", ['pin' => '000000'])->assertUnprocessable();
        }
        $this->postJson("/api/rooms/$id/join", ['pin' => '123456'])->assertStatus(429);
        $this->getJson("/api/rooms/$id")->assertJsonPath('data.member_count', 1);
    }

    public function test_only_the_room_owner_and_its_moderators_can_read_the_current_pin(): void
    {
        [$owner, $moderator, $guest, $outsider] = User::factory()->count(4)->create()->all();
        $id = $this->actingAs($owner)->postJson('/api/rooms', ['name'=>'Private PIN', 'language'=>'EN'])
            ->assertCreated()->json('room.id');
        $this->patchJson("/api/rooms/$id/pin", ['pin'=>'012345'])->assertOk()->assertDontSee('012345');
        $room = Room::where('public_id', $id)->firstOrFail();
        $encrypted = DB::table('rooms')->where('id', $room->id)->value('pin_encrypted');
        $this->assertNotSame('012345', $encrypted);
        $this->assertSame('012345', Crypt::decryptString($encrypted));
        $this->assertArrayNotHasKey('pin_encrypted', $room->toArray());
        $this->getJson("/api/rooms/$id/pin")->assertOk()->assertJsonPath('pin', '012345')
            ->assertJsonPath('needs_reset', false)->assertHeader('Cache-Control', 'no-store, private');
        $this->getJson("/api/rooms/$id")->assertDontSee('012345')->assertDontSee('pin_encrypted');
        $this->getJson('/api/rooms')->assertDontSee('012345')->assertDontSee('pin_encrypted');
        $this->actingAs($moderator)->postJson("/api/rooms/$id/join", ['pin'=>'012345'])->assertOk();
        $this->getJson("/api/rooms/$id/pin")->assertForbidden();
        $this->actingAs($owner)->patchJson("/api/rooms/$id/moderators/{$moderator->public_id}", ['moderator'=>true])->assertOk();
        $this->actingAs($moderator)->getJson("/api/rooms/$id/pin")->assertOk()->assertJsonPath('pin', '012345');
        $this->patchJson("/api/rooms/$id/pin", ['pin'=>'654321'])->assertOk()->assertDontSee('654321');
        $this->getJson("/api/rooms/$id/pin")->assertJsonPath('pin', '654321');
        $this->actingAs($guest)->postJson("/api/rooms/$id/join", ['pin'=>'654321'])->assertOk();
        $this->getJson("/api/rooms/$id/pin")->assertForbidden();
        $this->actingAs($outsider)->getJson("/api/rooms/$id/pin")->assertForbidden();
        $this->actingAs($owner)->patchJson("/api/rooms/$id/moderators/{$moderator->public_id}", ['moderator'=>false])->assertOk();
        $this->actingAs($moderator)->getJson("/api/rooms/$id/pin")->assertForbidden();
        $this->actingAs($owner)->patchJson("/api/rooms/$id/pin", ['pin'=>null])->assertOk();
        $this->getJson("/api/rooms/$id/pin")->assertJsonPath('pin', null)->assertJsonPath('needs_reset', false)
            ->assertJsonPath('requires_pin', false);
        $this->assertNull($room->fresh()->pin_encrypted);
    }

    public function test_legacy_or_unreadable_pin_can_be_reset_without_breaking_existing_entry(): void
    {
        [$owner, $guest] = User::factory()->count(2)->create()->all();
        $id = $this->actingAs($owner)->postJson('/api/rooms', ['name'=>'Legacy PIN', 'language'=>'EN'])
            ->assertCreated()->json('room.id');
        $room = Room::where('public_id', $id)->firstOrFail();
        $room->update(['pin_hash'=>Hash::make('123456')]);
        $this->getJson("/api/rooms/$id/pin")->assertOk()->assertJsonPath('pin', null)->assertJsonPath('needs_reset', true);
        $this->actingAs($guest)->postJson("/api/rooms/$id/join", ['pin'=>'123456'])->assertOk();
        $this->actingAs($owner)->patchJson("/api/rooms/$id/pin", ['pin'=>'012345'])->assertOk();
        $this->getJson("/api/rooms/$id/pin")->assertJsonPath('pin', '012345')->assertJsonPath('needs_reset', false);
        $room->update(['pin_encrypted'=>'unreadable-ciphertext']);
        $this->getJson("/api/rooms/$id/pin")->assertOk()->assertJsonPath('pin', null)->assertJsonPath('needs_reset', true);
        $room->update(['pin_encrypted'=>Crypt::encryptString('999999')]);
        $this->getJson("/api/rooms/$id/pin")->assertJsonPath('pin', null)->assertJsonPath('needs_reset', true);
    }
}
