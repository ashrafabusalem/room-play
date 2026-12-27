<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('room_seats', fn (Blueprint $table) =>
            $table->foreignId('reserved_for_user_id')->nullable()->constrained('users')->nullOnDelete());
    }

    public function down(): void
    {
        Schema::table('room_seats', fn (Blueprint $table) => $table->dropConstrainedForeignId('reserved_for_user_id'));
    }
};
