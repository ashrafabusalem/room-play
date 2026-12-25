<a class="admin-nav {{ request()->routeIs('admin.dashboard') ? 'admin-nav-active' : '' }}" href="{{ route('admin.dashboard') }}">Dashboard</a>
<a class="admin-nav {{ request()->routeIs('admin.users.*') ? 'admin-nav-active' : '' }}" href="{{ route('admin.users.index') }}">Users</a>
<a class="admin-nav {{ request()->routeIs('admin.rooms.*') ? 'admin-nav-active' : '' }}" href="{{ route('admin.rooms.index') }}">Rooms</a>
<a class="admin-nav {{ request()->routeIs('admin.reports.*') ? 'admin-nav-active' : '' }}" href="{{ route('admin.reports.index') }}">Reports</a>
<a class="admin-nav {{ request()->routeIs('admin.banners.*') ? 'admin-nav-active' : '' }}" href="{{ route('admin.banners.index') }}">Banners</a>
<a class="admin-nav {{ request()->routeIs('admin.offers.*') ? 'admin-nav-active' : '' }}" href="{{ route('admin.offers.index') }}">Offers</a>
<a class="admin-nav {{ request()->routeIs('admin.moments.*') ? 'admin-nav-active' : '' }}" href="{{ route('admin.moments.index') }}">Moments</a>
<a class="admin-nav {{ request()->routeIs('admin.game-prompts.*') ? 'admin-nav-active' : '' }}" href="{{ route('admin.game-prompts.index') }}">Game prompts</a>
<a class="admin-nav {{ request()->routeIs('admin.gifts.*') ? 'admin-nav-active' : '' }}" href="{{ route('admin.gifts.index') }}">Gifts</a>
<a class="admin-nav {{ request()->routeIs('admin.music-tracks.*') ? 'admin-nav-active' : '' }}" href="{{ route('admin.music-tracks.index') }}">Room music</a>
<a class="admin-nav {{ request()->routeIs('admin.audit.*') ? 'admin-nav-active' : '' }}" href="{{ route('admin.audit.index') }}">Audit log</a>
<a class="admin-nav {{ request()->routeIs('admin.engagement.*') ? 'admin-nav-active' : '' }}" href="{{ route('admin.engagement.index') }}">Missions & cosmetics</a>
<a class="admin-nav {{ request()->routeIs('admin.settings.*') ? 'admin-nav-active' : '' }}" href="{{ route('admin.settings.edit') }}">App settings</a>
