<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration {
    private const GIFTS = [
        ['lion', 'Royal Lion', 'الأسد الملكي', '🦁', 400],
        ['whale', 'Star Whale', 'حوت النجوم', '🐋', 250],
        ['monkey', 'Playful Monkey', 'القرد المرح', '🐒', 100],
    ];

    public function up(): void
    {
        foreach (self::GIFTS as $i => [$animation, $en, $ar, $emoji, $price]) {
            if (DB::table('gifts')->where('animation', $animation)->exists()) {
                continue;
            }
            DB::table('gifts')->insert([
                'name_en' => $en, 'name_ar' => $ar, 'emoji' => $emoji,
                'price' => $price, 'sort_order' => 26 + $i,
                'animation' => $animation, 'is_active' => true,
                'created_at' => now(), 'updated_at' => now(),
            ]);
        }
    }

    public function down(): void
    {
        // Keep all rows referenced by gift history.
        foreach (self::GIFTS as [$animation, $en]) {
            DB::table('gifts')->where('animation', $animation)->where('name_en', $en)
                ->whereNotIn('id', DB::table('room_gifts')->select('gift_id'))
                ->delete();
        }
    }
};
