<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    private const GIFTS = [
        ['Black Panther', 'الفهد الأسود', '🐆', 700, 25, 'panther'],
        ['Golden Eagle', 'النسر الذهبي', '🦅', 800, 26, 'eagle'],
    ];

    public function up(): void
    {
        foreach (self::GIFTS as [$en, $ar, $emoji, $price, $order, $animation]) {
            if (DB::table('gifts')->where('animation', $animation)->exists()) {
                continue;
            }
            DB::table('gifts')->insert([
                'name_en' => $en, 'name_ar' => $ar, 'emoji' => $emoji,
                'price' => $price, 'sort_order' => $order, 'animation' => $animation, 'is_active' => true,
                'created_at' => now(), 'updated_at' => now(),
            ]);
        }
    }

    public function down(): void
    {
        // Keep a row once gift history refers to it.
        foreach (self::GIFTS as [$en, , , , , $animation]) {
            DB::table('gifts')->where('animation', $animation)->where('name_en', $en)
                ->whereNotIn('id', DB::table('room_gifts')->select('gift_id'))->delete();
        }
    }
};
