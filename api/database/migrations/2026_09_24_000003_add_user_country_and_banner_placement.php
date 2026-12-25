<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->char('country_code', 2)->nullable();
            $table->char('room_country_code', 2)->nullable();
        });
        Schema::table('banners', function (Blueprint $table) {
            $table->string('placement', 12)->default('home')->index();
        });
    }

    public function down(): void
    {
        Schema::table('banners', function (Blueprint $table) {
            $table->dropColumn('placement');
        });
        Schema::table('users', function (Blueprint $table) {
            $table->dropColumn(['country_code', 'room_country_code']);
        });
    }
};
