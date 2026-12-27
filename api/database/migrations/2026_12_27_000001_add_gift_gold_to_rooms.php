<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('rooms', fn (Blueprint $table) => $table->unsignedBigInteger('gift_gold')->default(0));
        DB::table('room_gifts')->whereColumn('sender_id', '!=', 'recipient_id')
            ->selectRaw('room_id, sum(price) as gold')->groupBy('room_id')->get()
            ->each(fn ($row) => DB::table('rooms')->where('id', $row->room_id)->update(['gift_gold' => (int) $row->gold]));
    }

    public function down(): void
    {
        Schema::table('rooms', fn (Blueprint $table) => $table->dropColumn('gift_gold'));
    }
};
