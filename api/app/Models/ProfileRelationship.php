<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class ProfileRelationship extends Model
{
    protected $guarded = [];

    protected function casts(): array
    {
        return ['accepted_at' => 'datetime', 'ended_at' => 'datetime'];
    }

    public function lowerUser() { return $this->belongsTo(User::class, 'user_low_id')->withTrashed(); }
    public function higherUser() { return $this->belongsTo(User::class, 'user_high_id')->withTrashed(); }

    public function includes(User $user): bool
    {
        return $this->user_low_id === $user->id || $this->user_high_id === $user->id;
    }

    public function partner(User $user): User
    {
        return $this->user_low_id === $user->id ? $this->higherUser : $this->lowerUser;
    }
}
