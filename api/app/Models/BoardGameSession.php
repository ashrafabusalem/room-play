<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Str;

class BoardGameSession extends Model
{
    protected $guarded = [];

    protected $attributes = ['status' => 'lobby', 'version' => 0, 'players' => '[]', 'state' => '{}'];

    protected function casts(): array
    {
        return ['players' => 'array', 'state' => 'array', 'version' => 'integer',
            'started_at' => 'datetime', 'played_user_ids' => 'array', 'reward_policy' => 'array', 'reward_result' => 'array'];
    }

    protected static function booted(): void
    {
        static::creating(fn (self $session) => $session->public_id ??= (string) Str::uuid());
    }

    public function getRouteKeyName(): string
    {
        return 'public_id';
    }

    public function room(): BelongsTo
    {
        return $this->belongsTo(Room::class);
    }
}
