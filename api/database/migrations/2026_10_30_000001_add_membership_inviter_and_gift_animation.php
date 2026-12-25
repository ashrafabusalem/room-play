<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::table('room_group_join_requests', function (Blueprint $table) {
            $table->foreignId('invited_by')->nullable()->constrained('users')->nullOnDelete();
        });
        Schema::table('gifts', function (Blueprint $table) {
            $table->string('animation', 32)->nullable();
        });
        DB::table('gifts')->insert([
            'name_en' => 'Dragon', 'name_ar' => 'التنين', 'emoji' => '🐉',
            'price' => 500, 'sort_order' => 25, 'is_active' => true, 'animation' => 'dragon',
            'created_at' => now(), 'updated_at' => now(),
        ]);
        // Room restrictions now have a maximum duration of 24 hours.
        DB::table('room_bans')->whereNull('expires_at')->orWhere('expires_at', '>', now()->addDay())
            ->update(['expires_at' => now()->addDay()]);
    }

    public function down(): void
    {
        Schema::table('room_group_join_requests', fn (Blueprint $table) => $table->dropConstrainedForeignId('invited_by'));
        Schema::table('gifts', fn (Blueprint $table) => $table->dropColumn('animation'));
    }
};
