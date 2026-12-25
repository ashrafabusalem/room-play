<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class GroupConversation extends Model
{
    protected $guarded = [];
    public function members() { return $this->belongsToMany(User::class, 'group_conversation_members')->withPivot('last_read_message_id', 'created_at'); }
    public function messages() { return $this->hasMany(GroupMessage::class); }
}
