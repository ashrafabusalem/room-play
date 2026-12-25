<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::table('rooms', function (Blueprint $table) {
            $table->string('room_type', 20)->default('normal');
            $table->foreignId('wedding_groom_id')->nullable()->constrained('users')->nullOnDelete();
            $table->foreignId('wedding_bride_id')->nullable()->constrained('users')->nullOnDelete();
        });
    }
    public function down(): void
    {
        Schema::table('rooms', function (Blueprint $table) {
            $table->dropConstrainedForeignId('wedding_groom_id');
            $table->dropConstrainedForeignId('wedding_bride_id');
            $table->dropColumn('room_type');
        });
    }
};
