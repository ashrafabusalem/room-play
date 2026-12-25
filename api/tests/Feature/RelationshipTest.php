<?php

namespace Tests\Feature;

use App\Events\RelationshipRequestArrived;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Event;
use Tests\TestCase;

class RelationshipTest extends TestCase
{
    use RefreshDatabase;

    public function test_connections_require_the_other_person_to_accept_and_only_participants_see_pending_requests(): void
    {
        Event::fake([RelationshipRequestArrived::class]);
        [$alice, $bob, $stranger] = User::factory()->count(3)->create()->all();
        $this->actingAs($alice)->postJson("/api/profiles/{$bob->public_id}/relationships", [
            'type' => 'dating',
        ])->assertCreated()->assertJsonPath('relationship.status', 'pending');
        $id = (int) $this->getJson("/api/profiles/{$bob->public_id}")
            ->assertJsonPath('profile.relationships.0.requested_by_me', true)
            ->json('profile.relationships.0.id');
        Event::assertDispatched(RelationshipRequestArrived::class,
            fn ($event) => $event->recipientPublicId === $bob->public_id
                && $event->relationshipId === $id);

        $this->actingAs($stranger)->getJson("/api/profiles/{$bob->public_id}")
            ->assertJsonCount(0, 'profile.relationships');
        $this->getJson('/api/relationships/pending')->assertJsonCount(0, 'relationships');
        $this->actingAs($bob)->getJson('/api/relationships/pending')
            ->assertJsonCount(1, 'relationships')
            ->assertJsonPath('relationships.0.id', $id)
            ->assertJsonPath('relationships.0.partner.id', $alice->public_id);
        $this->actingAs($alice)->patchJson("/api/relationships/$id", ['action' => 'accept'])
            ->assertForbidden();
        $this->actingAs($bob)->patchJson("/api/relationships/$id", ['action' => 'accept'])
            ->assertOk()->assertJsonPath('relationship.status', 'accepted');
        $this->getJson('/api/relationships/pending')->assertJsonCount(0, 'relationships');
        $this->actingAs($stranger)->getJson("/api/profiles/{$bob->public_id}")
            ->assertJsonPath('profile.relationships.0.type', 'dating');

        $this->actingAs($alice)->patchJson("/api/relationships/$id", ['action' => 'end'])
            ->assertOk()->assertJsonPath('relationship.status', 'ended');
        $this->getJson("/api/profiles/{$bob->public_id}")
            ->assertJsonCount(0, 'profile.relationships');
    }

    public function test_romantic_connections_are_exclusive_but_brotherhood_is_not(): void
    {
        [$alice, $bob, $charlie, $dana] = User::factory()->count(4)->create()->all();
        $id = $this->actingAs($alice)->postJson("/api/profiles/{$bob->public_id}/relationships", [
            'type' => 'engaged',
        ])->assertCreated()->json('relationship.id');
        $this->actingAs($bob)->patchJson("/api/relationships/$id", ['action' => 'accept'])->assertOk();

        $this->actingAs($charlie)->postJson("/api/profiles/{$alice->public_id}/relationships", [
            'type' => 'married',
        ])->assertStatus(409);
        $brotherhood = $this->postJson("/api/profiles/{$alice->public_id}/relationships", [
            'type' => 'brotherhood',
        ])->assertCreated()->json('relationship.id');
        $this->actingAs($alice)->patchJson("/api/relationships/$brotherhood", ['action' => 'accept'])
            ->assertOk();
        $this->actingAs($dana)->postJson("/api/profiles/{$alice->public_id}/relationships", [
            'type' => 'brotherhood',
        ])->assertCreated();
    }

    public function test_type_changes_require_new_consent_and_blocked_profiles_cannot_request(): void
    {
        [$alice, $bob] = User::factory()->count(2)->create()->all();
        $id = $this->actingAs($alice)->postJson("/api/profiles/{$bob->public_id}/relationships", [
            'type' => 'dating',
        ])->assertCreated()->json('relationship.id');
        $this->actingAs($bob)->patchJson("/api/relationships/$id", ['action' => 'accept'])->assertOk();
        $this->actingAs($alice)->postJson("/api/profiles/{$bob->public_id}/relationships", [
            'type' => 'married',
        ])->assertCreated()->assertJsonPath('relationship.type', 'dating')
            ->assertJsonPath('relationship.pending_type', 'married');
        $this->actingAs($bob)->getJson("/api/profiles/{$alice->public_id}")
            ->assertJsonPath('profile.relationships.0.pending_type', 'married');
        $this->getJson('/api/relationships/pending')
            ->assertJsonPath('relationships.0.pending_type', 'married');
        $this->patchJson("/api/relationships/$id", ['action' => 'decline'])->assertOk()
            ->assertJsonPath('relationship.type', 'dating')
            ->assertJsonPath('relationship.pending_type', null);
        $this->actingAs($alice)->postJson("/api/profiles/{$bob->public_id}/relationships", [
            'type' => 'engaged',
        ])->assertCreated();
        $this->actingAs($bob)->patchJson("/api/relationships/$id", ['action' => 'accept'])
            ->assertOk()->assertJsonPath('relationship.type', 'engaged');

        $this->actingAs($bob)->postJson("/api/profiles/{$alice->public_id}/block")
            ->assertOk();
        $this->assertDatabaseHas('profile_relationships', ['id' => $id, 'status' => 'ended']);
        $this->actingAs($alice)->postJson("/api/profiles/{$bob->public_id}/relationships", [
            'type' => 'married',
        ])->assertForbidden();
        $this->getJson("/api/profiles/{$bob->public_id}")
            ->assertJsonCount(0, 'profile.relationships');
    }
}
