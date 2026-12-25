<?php

namespace Tests\Feature;

use App\Models\Banner;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class RoomDiscoveryPreferencesTest extends TestCase
{
    use RefreshDatabase;

    public function test_registration_country_defaults_browsing_and_selection_persists(): void
    {
        $catalog = $this->getJson('/api/room-country-catalog')->assertOk()->json('countries');
        $this->assertCount(244, $catalog);
        $this->assertSame('الأردن', collect($catalog)->firstWhere('code', 'JO')['name_ar']);
        $this->getJson('/api/room-countries')->assertUnauthorized();

        $response = $this->postJson('/api/register', [
            'name' => 'Ashraf', 'email' => 'ashraf@example.com',
            'password' => 'correct-horse', 'country_code' => 'JO',
        ])->assertCreated()->assertJsonPath('user.country_code', 'JO')
            ->assertJsonPath('user.room_country_code', null);
        $token = $response->json('token');
        $this->withToken($token)->patchJson('/api/profile', [
            'room_country_code' => 'AE',
        ])->assertOk()->assertJsonPath('user.country_code', 'JO')
            ->assertJsonPath('user.room_country_code', 'AE');
        $this->withToken($token)->getJson('/api/me')->assertOk()
            ->assertJsonPath('user.room_country_code', 'AE');
        $this->assertDatabaseHas('users', ['email' => 'ashraf@example.com',
            'country_code' => 'JO', 'room_country_code' => 'AE']);
        $this->withToken($token)->patchJson('/api/profile', [
            'room_country_code' => 'XX',
        ])->assertUnprocessable()->assertJsonValidationErrors('room_country_code');
        $this->postJson('/api/register', [
            'name' => 'Other', 'email' => 'other@example.com',
            'password' => 'correct-horse', 'country_code' => 'XX',
        ])->assertUnprocessable()->assertJsonValidationErrors('country_code');
    }

    public function test_admin_room_banners_do_not_replace_home_banners(): void
    {
        Banner::query()->delete();
        $admin = User::factory()->create(['is_admin' => true]);
        $this->actingAs($admin)->post('/admin/banners', [
            'title_en' => 'Explore', 'title_ar' => 'استكشف',
            'placement' => 'rooms', 'action_type' => 'url',
            'action_value' => 'https://example.com', 'sort_order' => 1,
            'is_active' => '1',
        ])->assertRedirect();
        $this->actingAs($admin)->post('/admin/banners', [
            'title_en' => 'Home', 'title_ar' => 'الرئيسية',
            'placement' => 'home', 'action_type' => 'games',
            'sort_order' => 2, 'is_active' => '1',
        ])->assertRedirect();
        $this->withHeader('Accept-Language', 'ar')->getJson('/api/content')->assertOk()
            ->assertJsonCount(1, 'banners')->assertJsonPath('banners.0.title', 'الرئيسية')
            ->assertJsonCount(1, 'room_banners')->assertJsonPath('room_banners.0.title', 'استكشف')
            ->assertJsonPath('room_banners.0.action_value', 'https://example.com');
        $this->actingAs($admin)->get('/admin/banners')->assertOk()
            ->assertSee('Rooms → Explore');
    }
}
