<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('moments', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->uuid('request_id');
            $t->text('caption')->nullable();
            $t->string('image_path')->nullable();
            $t->timestamp('hidden_at')->nullable();
            $t->timestamps();
            $t->softDeletes();
            $t->unique(['user_id', 'request_id']);
            $t->index(['user_id', 'id']);
        });
        Schema::create('moment_likes', function (Blueprint $t) {
            $t->foreignId('moment_id')->constrained()->cascadeOnDelete();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->unique(['moment_id', 'user_id']);
        });
        Schema::create('moment_comments', function (Blueprint $t) {
            $t->id();
            $t->foreignId('moment_id')->constrained()->cascadeOnDelete();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->uuid('request_id');
            $t->text('body');
            $t->timestamps();
            $t->softDeletes();
            $t->unique(['user_id', 'request_id']);
            $t->index(['moment_id', 'id']);
        });
        Schema::create('moment_reports', function (Blueprint $t) {
            $t->id();
            $t->foreignId('moment_id')->constrained()->cascadeOnDelete();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->string('reason', 500);
            $t->timestamp('reviewed_at')->nullable();
            $t->timestamps();
            $t->unique(['moment_id', 'user_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('moment_reports');
        Schema::dropIfExists('moment_comments');
        Schema::dropIfExists('moment_likes');
        Schema::dropIfExists('moments');
    }
};
