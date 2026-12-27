<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        if (DB::table('gifts')->where('animation', 'tiger')->exists()) {
            return;
        }
        DB::table('gifts')->insert([
            'name_en' => 'White Tiger', 'name_ar' => 'النمر الأبيض', 'emoji' => '🐅',
            'price' => 600, 'sort_order' => 24, 'animation' => 'tiger', 'is_active' => true,
            'created_at' => now(), 'updated_at' => now(),
        ]);
    }

    public function down(): void
    {
        // Keep the row once gift history refers to it.
        DB::table('gifts')->where('animation', 'tiger')->where('name_en', 'White Tiger')
            ->whereNotIn('id', DB::table('room_gifts')->select('gift_id'))->delete();
    }
};
