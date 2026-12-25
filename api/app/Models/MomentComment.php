<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;

class MomentComment extends Model
{
    use SoftDeletes;
    protected $guarded = [];
    public function author() { return $this->belongsTo(User::class, 'user_id'); }
    public function parent() { return $this->belongsTo(self::class, 'parent_id'); }
}
