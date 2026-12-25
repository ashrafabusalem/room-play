<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\{Schema,DB};
return new class extends Migration {
    public function up(): void {
        Schema::table('room_seats', fn (Blueprint $table) => $table->boolean('mic_locked')->default(false));
        foreach (DB::table('room_members')->where('mic_locked',true)->get() as $member) {
            DB::table('room_seats')->where(['room_id'=>$member->room_id,'user_id'=>$member->user_id])->update(['mic_locked'=>true,'mic_muted'=>true]);
        }
    }
    public function down(): void { Schema::table('room_seats', fn (Blueprint $table) => $table->dropColumn('mic_locked')); }
};
