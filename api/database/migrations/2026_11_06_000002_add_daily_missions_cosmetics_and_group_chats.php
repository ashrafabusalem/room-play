<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('daily_mission_definitions', function (Blueprint $t) {
            $t->string('key', 40)->primary();
            $t->unsignedInteger('target')->default(1);
            $t->unsignedInteger('gold')->default(5);
            $t->boolean('enabled')->default(true);
        });
        DB::table('daily_mission_definitions')->insert([
            ['key'=>'check_in', 'target'=>1, 'gold'=>5, 'enabled'=>true],
            ['key'=>'play_game', 'target'=>1, 'gold'=>10, 'enabled'=>true],
            ['key'=>'play_three', 'target'=>3, 'gold'=>20, 'enabled'=>true],
        ]);
        Schema::create('daily_mission_claims', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->string('mission_key', 40);
            $t->date('day');
            $t->unsignedInteger('gold');
            $t->timestamp('created_at');
            $t->unique(['user_id', 'mission_key', 'day']);
        });
        Schema::create('cosmetics', function (Blueprint $t) {
            $t->string('key', 40)->primary();
            $t->string('name_en', 80);
            $t->string('name_ar', 80);
            $t->string('style', 20);
            $t->string('metric', 30);
            $t->unsignedInteger('target');
            $t->boolean('enabled')->default(true);
        });
        DB::table('cosmetics')->insert([
            ['key'=>'violet_orbit', 'name_en'=>'Violet Orbit', 'name_ar'=>'مدار بنفسجي', 'style'=>'violet', 'metric'=>'check_ins', 'target'=>1, 'enabled'=>true],
            ['key'=>'aqua_wave', 'name_en'=>'Aqua Wave', 'name_ar'=>'الموجة الزرقاء', 'style'=>'aqua', 'metric'=>'check_ins', 'target'=>3, 'enabled'=>true],
            ['key'=>'gold_crown', 'name_en'=>'Golden Crown', 'name_ar'=>'التاج الذهبي', 'style'=>'gold', 'metric'=>'games', 'target'=>10, 'enabled'=>true],
            ['key'=>'rose_bloom', 'name_en'=>'Rose Bloom', 'name_ar'=>'زهرة الورد', 'style'=>'rose', 'metric'=>'friends', 'target'=>5, 'enabled'=>true],
        ]);
        Schema::table('users', fn (Blueprint $t) => $t->string('avatar_frame_key', 40)->nullable());
        Schema::create('user_cosmetics', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->string('cosmetic_key', 40);
            $t->timestamp('unlocked_at');
            $t->unique(['user_id', 'cosmetic_key']);
        });
        Schema::create('group_conversations', function (Blueprint $t) {
            $t->id();
            $t->string('name', 80);
            $t->foreignId('owner_id')->constrained('users')->cascadeOnDelete();
            $t->timestamps();
        });
        Schema::create('group_conversation_members', function (Blueprint $t) {
            $t->id();
            $t->foreignId('group_conversation_id')->constrained()->cascadeOnDelete();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->unsignedBigInteger('last_read_message_id')->default(0);
            $t->timestamp('created_at');
            $t->unique(['group_conversation_id', 'user_id']);
        });
        Schema::create('group_messages', function (Blueprint $t) {
            $t->id();
            $t->foreignId('group_conversation_id')->constrained()->cascadeOnDelete();
            $t->foreignId('sender_id')->constrained('users')->cascadeOnDelete();
            $t->uuid('client_id');
            $t->text('body');
            $t->timestamps();
            $t->unique(['group_conversation_id', 'sender_id', 'client_id'], 'group_message_request_unique');
            $t->index(['group_conversation_id', 'id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('group_messages');
        Schema::dropIfExists('group_conversation_members');
        Schema::dropIfExists('group_conversations');
        Schema::dropIfExists('user_cosmetics');
        Schema::table('users', fn (Blueprint $t) => $t->dropColumn('avatar_frame_key'));
        Schema::dropIfExists('cosmetics');
        Schema::dropIfExists('daily_mission_claims');
        Schema::dropIfExists('daily_mission_definitions');
    }
};
