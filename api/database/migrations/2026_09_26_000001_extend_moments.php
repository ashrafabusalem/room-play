<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::table('moments', function (Blueprint $table) {
            $table->json('image_paths')->nullable();
        });
        Schema::table('moment_comments', function (Blueprint $table) {
            $table->foreignId('parent_id')->nullable()->after('moment_id')
                ->constrained('moment_comments')->nullOnDelete();
        });
    }

    public function down(): void
    {
        Schema::table('moment_comments', fn (Blueprint $table) => $table->dropConstrainedForeignId('parent_id'));
        Schema::table('moments', fn (Blueprint $table) => $table->dropColumn('image_paths'));
    }
};
