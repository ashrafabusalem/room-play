<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::table('app_settings', function (Blueprint $table) {
            $table->unsignedInteger('game_winner_gold')->default(50);
            $table->unsignedInteger('game_completion_gold')->default(10);
            $table->unsignedInteger('game_reward_daily_limit')->default(10);
            $table->unsignedInteger('game_reward_min_seconds')->default(60);
        });
        Schema::table('board_game_sessions', function (Blueprint $table) {
            $table->timestamp('started_at')->nullable();
            $table->json('played_user_ids')->nullable();
            $table->json('reward_policy')->nullable();
            $table->json('reward_result')->nullable();
        });
        Schema::create('game_rewards', function (Blueprint $table) {
            $table->id();
            $table->foreignId('session_id')->constrained('board_game_sessions');
            $table->foreignId('user_id')->constrained('users');
            $table->unsignedInteger('amount');
            $table->timestamp('created_at');
            $table->unique(['session_id', 'user_id']);
            $table->index(['user_id', 'created_at']);
        });
    }
    public function down(): void
    {
        Schema::dropIfExists('game_rewards');
        Schema::table('board_game_sessions', fn (Blueprint $t) => $t->dropColumn(['started_at','played_user_ids','reward_policy','reward_result']));
        Schema::table('app_settings', fn (Blueprint $t) => $t->dropColumn(['game_winner_gold','game_completion_gold','game_reward_daily_limit','game_reward_min_seconds']));
    }
};
