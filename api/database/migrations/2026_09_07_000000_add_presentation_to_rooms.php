<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::table('rooms', function (Blueprint $table) {
            $table->string('image_path')->nullable()->after('name');
            $table->string('background_path')->nullable()->after('image_path');
            $table->string('description', 300)->nullable()->after('background_path');
        });
    }

    public function down(): void
    {
        Schema::table('rooms', fn (Blueprint $table) => $table->dropColumn(['image_path', 'background_path', 'description']));
    }
};
