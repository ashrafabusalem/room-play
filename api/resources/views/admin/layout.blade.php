<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="csrf-token" content="{{ csrf_token() }}">
    <title>@yield('title', 'Admin') · Room Play</title>
    @vite(['resources/css/app.css', 'resources/js/app.js'])
</head>
<body class="min-h-screen bg-[#01050e] text-white antialiased">
    <div class="min-h-screen lg:grid lg:grid-cols-[260px_minmax(0,1fr)]">
        <aside class="z-20 border-b border-[#202638] bg-[#0e131d] lg:sticky lg:top-0 lg:flex lg:h-screen lg:flex-col lg:border-b-0 lg:border-r">
            <div class="hidden h-20 items-center px-6 lg:flex">
                <a href="{{ route('admin.dashboard') }}" class="flex items-center gap-3">
                    <span class="grid size-10 place-items-center rounded-2xl bg-gradient-to-br from-[#634bf7] to-[#4a9bf7] font-black">RP</span>
                    <span><strong class="block text-lg">Room Play</strong><small class="text-[#9ca3ae]">Control center</small></span>
                </a>
            </div>
            <details class="admin-mobile-menu lg:hidden">
                <summary class="flex min-h-16 cursor-pointer list-none items-center justify-between gap-3 px-4 marker:hidden">
                    <span class="flex min-w-0 items-center gap-3">
                        <span class="grid size-9 shrink-0 place-items-center rounded-xl bg-gradient-to-br from-[#634bf7] to-[#4a9bf7] text-sm font-black">RP</span>
                        <span class="min-w-0"><strong class="block truncate text-sm">Room Play</strong><small class="block truncate text-xs text-[#9ca3ae]">Control center</small></span>
                    </span>
                    <span class="rounded-xl border border-[#2a3140] px-3 py-2 text-xs font-semibold text-white">Menu <span aria-hidden="true">▾</span></span>
                </summary>
                <nav aria-label="Admin sections" class="grid max-h-[55vh] grid-cols-2 gap-1 overflow-y-auto border-t border-[#202638] px-3 py-3">
                    @include('admin.nav-links')
                </nav>
                <div class="flex items-center justify-between gap-3 border-t border-[#202638] px-4 py-3 text-sm">
                    <span class="min-w-0 truncate text-[#9ca3ae]">{{ auth()->user()->name }}</span>
                    <a class="text-[#a99cff]" href="{{ route('admin.password.edit') }}">Password</a>
                    <form method="POST" action="{{ route('admin.logout') }}">@csrf<button class="text-[#a99cff]">Sign out</button></form>
                </div>
            </details>
            <nav aria-label="Admin sections" class="hidden min-h-0 flex-1 space-y-1 overflow-y-auto px-4 pb-4 lg:block">
                @include('admin.nav-links')
            </nav>
            <div class="hidden p-5 pt-0 lg:block">
                <div class="rounded-2xl border border-[#2a3140] bg-[#14172b] p-4">
                    <p class="truncate text-sm font-semibold">{{ auth()->user()->name }}</p>
                    <p class="truncate text-xs text-[#9ca3ae]">{{ auth()->user()->email }}</p>
                    <a class="mt-3 block text-sm text-[#9ca3ae] hover:text-white" href="{{ route('admin.password.edit') }}">Change password</a>
                    <form method="POST" action="{{ route('admin.logout') }}" class="mt-3">@csrf
                        <button class="text-sm text-[#9ca3ae] hover:text-white">Sign out</button>
                    </form>
                </div>
            </div>
        </aside>

        <main class="min-w-0">
            <header class="flex min-h-16 items-center justify-between border-b border-[#111928] px-4 sm:px-5 lg:min-h-20 lg:px-8">
                <div><p class="text-xs font-semibold uppercase tracking-[.2em] text-[#7361e9]">Room Play Admin</p><h1 class="mt-1 text-xl font-bold">@yield('heading', 'Dashboard')</h1></div>
                <div class="size-10 rounded-full bg-gradient-to-br from-[#31194e] to-[#6d2c8f] text-center text-sm font-bold leading-10">{{ strtoupper(substr(auth()->user()->name, 0, 1)) }}</div>
            </header>
            <div class="min-w-0 p-4 sm:p-5 lg:p-8">
                @if(session('success'))<div class="mb-6 rounded-2xl border border-[#30a46c]/40 bg-[#30a46c]/10 px-4 py-3 text-sm text-[#71d9a5]">{{ session('success') }}</div>@endif
                @yield('content')
            </div>
        </main>
    </div>
</body>
</html>
