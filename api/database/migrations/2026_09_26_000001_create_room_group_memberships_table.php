<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('room_group_memberships', function (Blueprint $table) {
            $table->foreignId('room_id')->constrained()->cascadeOnDelete();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->timestamps();
            $table->primary(['room_id', 'user_id']);
            $table->index('user_id');
        });

        // Existing room members were already shown under Mine. Preserve that
        // relationship when live presence and lasting group membership split.
        DB::table('room_members')
            ->join('rooms', 'rooms.id', '=', 'room_members.room_id')
            ->whereNull('rooms.closed_at')
            ->select('room_members.id', 'room_members.room_id', 'room_members.user_id')
            ->orderBy('room_members.id')
            ->chunkById(500, function ($members) {
                $now = now();
                DB::table('room_group_memberships')->insertOrIgnore($members->map(fn ($member) => [
                    'room_id' => $member->room_id,
                    'user_id' => $member->user_id,
                    'created_at' => $now,
                    'updated_at' => $now,
                ])->all());
            }, 'room_members.id', 'id');
    }

    public function down(): void
    {
        Schema::dropIfExists('room_group_memberships');
    }
};
