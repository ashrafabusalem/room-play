@extends('admin.layout') @php($editing=$gift->exists) @section('title',$editing?'Edit gift':'Add gift') @section('heading',$editing?'Edit gift':'Add gift') @section('content')
@if($errors->any())<div class="mb-6 rounded-2xl bg-[#e5484d]/10 p-4 text-[#ff8589]">{{ $errors->first() }}</div>@endif
<form method="POST" action="{{ $editing?route('admin.gifts.update',$gift):route('admin.gifts.store') }}" class="admin-card max-w-3xl space-y-5">@csrf @if($editing)@method('PUT')@endif
<div class="grid gap-5 md:grid-cols-2"><label><span class="admin-label">English name</span><input class="admin-input" name="name_en" value="{{ old('name_en',$gift->name_en) }}" required></label><label dir="rtl"><span class="admin-label">الاسم العربي</span><input class="admin-input text-right" name="name_ar" value="{{ old('name_ar',$gift->name_ar) }}" required></label><label><span class="admin-label">Emoji</span><input class="admin-input text-2xl" name="emoji" maxlength="20" value="{{ old('emoji',$gift->emoji??'🎁') }}" required></label><label><span class="admin-label">Gold price</span><input class="admin-input" type="number" min="1" name="price" value="{{ old('price',$gift->price??10) }}" required></label><label><span class="admin-label">Display order</span><input class="admin-input" type="number" min="0" name="sort_order" value="{{ old('sort_order',$gift->sort_order??0) }}" required></label></div>
<label class="block"><span class="admin-label">Full-screen animation / حركة الهدية</span>
<select class="admin-input" name="animation">
<option value="">Standard / عادية</option>
@foreach(['dragon'=>'Dragon / التنين','lion'=>'Lion / الأسد','whale'=>'Whale / الحوت','monkey'=>'Monkey / القرد','tiger'=>'White Tiger / النمر الأبيض','panther'=>'Black Panther / الفهد الأسود','eagle'=>'Golden Eagle / النسر الذهبي'] as $key=>$title)
<option value="{{ $key }}" @selected(old('animation',$gift->animation)===$key)>{{ $title }}</option>
@endforeach
</select></label>
<label class="flex gap-2"><input type="checkbox" name="is_active" value="1" @checked(old('is_active',$gift->exists?$gift->is_active:true))> Available in the app</label><div class="flex gap-3"><button class="admin-primary">Save gift</button>@if($editing)<button type="button" class="admin-danger" onclick="if(confirm('Delete this gift?'))document.getElementById('delete-gift').submit()">Delete</button>@endif</div></form>
@if($editing)<form id="delete-gift" method="POST" action="{{ route('admin.gifts.destroy',$gift) }}">@csrf @method('DELETE')</form>@endif @endsection
