<section class="admin-card mb-6">
    <h2 class="mb-2 font-bold">Home artwork / صور الصفحة الرئيسية</h2>
    <p class="mb-4 text-sm text-[#9ca3ae]">{{ ($selectable ?? false) ? 'Choose existing artwork, or upload your own image above. An upload takes priority. / اختر صورة جاهزة أو ارفع صورتك الخاصة؛ الأولوية للصورة المرفوعة.' : 'Artwork used by the mobile app. Open a banner to select an image. Game covers are bundled in APK v34. / صور التطبيق؛ افتح البانر لاختيار صورة. أغلفة الألعاب مضمّنة في الإصدار 34.' }}</p>
    @if($selectable ?? false)
        <label class="mb-4 flex items-center gap-2"><input type="radio" name="artwork" value="" @checked(!old('artwork'))> Keep current image / إبقاء الصورة الحالية</label>
    @endif
    <div style="display:grid;gap:16px;grid-template-columns:repeat(auto-fit,minmax(180px,1fr))">
        @foreach(\App\Support\HomeArtwork::LABELS as $key => $label)
            <div class="rounded-xl border border-[#202638] p-3">
                <img src="{{ asset(\App\Support\HomeArtwork::path($key)) }}" alt="{{ $label }}" class="mb-3 rounded-lg" style="height:128px;width:100%;object-fit:cover" loading="lazy">
                @if($selectable ?? false)
                    <label class="flex items-center gap-2 text-sm"><input type="radio" name="artwork" value="{{ $key }}" @checked(old('artwork') === $key)> {{ $label }}</label>
                @else
                    <a class="text-sm text-[#a99cff]" href="{{ asset(\App\Support\HomeArtwork::path($key)) }}" download>{{ $label }} ↓</a>
                @endif
            </div>
        @endforeach
    </div>
</section>
