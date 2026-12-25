@extends('admin.layout')
@section('title','Missions & cosmetics')
@section('heading','Missions & cosmetics / المهام والمظاهر')
@section('content')
@if($errors->any())<div class="admin-card mb-4 text-red-400">{{ $errors->first() }}</div>@endif
<section class="admin-card mb-6">
<h2 class="font-bold text-lg">Daily missions / المهام اليومية</h2>
<p class="text-sm text-[#9ca3ae] my-3">Reset at 00:00 UTC. Only completed online games with actual participation count. Each reward can be claimed once per account per day. Changes apply to unclaimed rewards; existing ledger entries stay unchanged.</p>
<div class="grid gap-4 lg:grid-cols-3">
@foreach($missions as $mission)
<form class="min-w-0 rounded-2xl border border-[#2a3140] p-4 space-y-3" method="POST" action="{{ route('admin.engagement.mission',$mission->key) }}">@csrf @method('PUT')
<h3 class="font-bold">{{ ['check_in'=>'Daily check-in / تسجيل الحضور','play_game'=>'Complete a game / أكمل لعبة','play_three'=>'Game challenge / تحدي الألعاب'][$mission->key] }}</h3>
<label class="block"><span class="admin-label">Gold / الذهب</span><input class="admin-input" type="number" min="0" max="1000" required name="gold" value="{{ $mission->gold }}"></label>
<label class="block"><span class="admin-label">Target / الهدف</span><input class="admin-input" type="number" min="1" max="100" required name="target" value="{{ $mission->target }}" @readonly($mission->key==='check_in')></label>
<label class="flex gap-2 items-center"><input type="checkbox" name="enabled" value="1" @checked($mission->enabled)>Enabled / مفعّل</label>
<button class="admin-primary">Save / حفظ</button>
</form>
@endforeach
</div></section>
<section class="admin-card">
<h2 class="font-bold text-lg">Avatar frames / إطارات الصور</h2>
<p class="text-sm text-[#9ca3ae] my-3">Earned through play, friends or daily check-ins. Equipped frames appear on profiles, in rooms and in chat. Disabling a frame hides it without deleting earned ownership.</p>
<div class="grid gap-4 lg:grid-cols-2">
@foreach($cosmetics as $item)
<form class="min-w-0 rounded-2xl border border-[#2a3140] p-4 space-y-3" method="POST" action="{{ route('admin.engagement.cosmetic',$item->key) }}">@csrf @method('PUT')
<div class="grid gap-3 sm:grid-cols-2">
<label><span class="admin-label">English name</span><input class="admin-input" required maxlength="80" name="name_en" value="{{ $item->name_en }}"></label>
<label dir="rtl"><span class="admin-label">الاسم بالعربية</span><input class="admin-input" required maxlength="80" name="name_ar" value="{{ $item->name_ar }}"></label>
<label><span class="admin-label">Appearance / المظهر</span><select class="admin-input" name="style">@foreach(['violet','aqua','gold','rose'] as $style)<option value="{{ $style }}" @selected($item->style===$style)>{{ ucfirst($style) }}</option>@endforeach</select></label>
<label><span class="admin-label">Unlock by / شرط الفتح</span><select class="admin-input" name="metric">@foreach(['check_ins'=>'Check-in days / أيام الحضور','games'=>'Completed games / ألعاب مكتملة','friends'=>'Friends / أصدقاء'] as $metric=>$label)<option value="{{ $metric }}" @selected($item->metric===$metric)>{{ $label }}</option>@endforeach</select></label>
</div>
<label class="block"><span class="admin-label">Target / الهدف</span><input class="admin-input" type="number" min="1" max="10000" required name="target" value="{{ $item->target }}"></label>
<label class="flex gap-2 items-center"><input type="checkbox" name="enabled" value="1" @checked($item->enabled)>Enabled / مفعّل</label>
<button class="admin-primary">Save / حفظ</button>
</form>
@endforeach
</div></section>
@endsection
