import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../widgets/arcade_frame.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models.dart';
import '../../data/content_repository.dart';
import '../../data/room_country.dart';
import '../../data/room_repository.dart';
import '../auth/auth_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/common.dart';
import '../../widgets/blurred_network_image.dart';
import 'room_screen.dart';
import 'room_like_button.dart';
import 'country_picker.dart';
import '../search/search_screen.dart';
import '../games/games_screen.dart';
import '../home/offers_screen.dart';
import '../home/home_links.dart';

enum _RoomSection { mine, explore, country }

enum _MineFilter { memberships, recent, liked, live }

/// Browse owned/joined rooms, discover rooms, or browse by country.
class RoomsScreen extends StatefulWidget {
  const RoomsScreen({super.key, this.onCreate});
  final VoidCallback? onCreate;

  @override
  State<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends State<RoomsScreen> {
  List<Room> _rooms = const [];
  List<HeroBanner> _banners = const [];
  String? _bannersLocale;
  List<Room> _mine = const [];
  List<Room> _countryRooms = const [];
  List<RoomCountry> _countries = const [];
  RoomCountry? _country;
  _RoomSection _section = _RoomSection.mine;
  String _filter = 'recommended';
  bool _loaded = false;
  bool _loading = false;
  bool _pendingLoad = false;
  _MineFilter _mineFilter = _MineFilter.memberships;
  int _globeTurn = 0;
  int _likeRevision = 0;
  List<Room> _favorites = const [];
  List<Room> _liveRooms = const [];
  List<Room> _recentRooms = const [];
  final Set<String> _saving = {};
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    RoomRepository.membershipChanges.addListener(_membershipChanged);
    RoomRepository.groupMembershipChanges.addListener(_groupMembershipChanged);
    RoomRepository.roomLikeChanges.addListener(_likeChanged);
  }

  void _likeChanged() {
    final change = RoomRepository.roomLikeChanges.value;
    if (!mounted ||
        change == null ||
        change.userId != AuthScope.of(context).publicId) {
      return;
    }
    _likeRevision++;
    unawaited(_load());
  }

  void _membershipChanged() {
    final room = RoomRepository.membershipChanges.value;
    if (!mounted || room == null) return;
    setState(() {
      if (room.isClosed) {
        _rooms = _rooms.where((item) => item.id != room.id).toList();
        _mine = _mine.where((item) => item.id != room.id).toList();
        _countryRooms = _countryRooms
            .where((item) => item.id != room.id)
            .toList();
        _favorites = _favorites.where((item) => item.id != room.id).toList();
        _recentRooms = _recentRooms
            .where((item) => item.id != room.id)
            .toList();
        _liveRooms = _liveRooms.where((item) => item.id != room.id).toList();
        return;
      }
      _rooms = [for (final r in _rooms) r.id == room.id ? room : r];
      _mine = [for (final r in _mine) r.id == room.id ? room : r];
      _countryRooms = [
        for (final r in _countryRooms) r.id == room.id ? room : r,
      ];
      _favorites = [for (final r in _favorites) r.id == room.id ? room : r];
      _recentRooms = [for (final r in _recentRooms) r.id == room.id ? room : r];
      _liveRooms = [for (final r in _liveRooms) r.id == room.id ? room : r];
    });
  }

  void _groupMembershipChanged() {
    final room = RoomRepository.groupMembershipChanges.value;
    if (!mounted || room == null) return;
    setState(() {
      _mine = room.isGroupMember
          ? [room, ..._mine.where((item) => item.id != room.id)]
          : _mine.where((item) => item.id != room.id).toList();
    });
  }

  List<Room> _merge(List<Room> incoming, List<Room> existing) => [
    for (final room in incoming)
      existing
              .where(
                (r) => r.id == room.id && r.stateVersion > room.stateVersion,
              )
              .firstOrNull ??
          room,
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context).languageCode;
    if (_bannersLocale != locale) {
      _bannersLocale = locale;
      unawaited(_loadBanners(locale));
    }
    if (_loaded) return;
    _loaded = true;
    unawaited(_loadCountries());
    unawaited(_load());
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => unawaited(_load()),
    );
  }

  @override
  void dispose() {
    RoomRepository.membershipChanges.removeListener(_membershipChanged);
    RoomRepository.groupMembershipChanges.removeListener(
      _groupMembershipChanged,
    );
    RoomRepository.roomLikeChanges.removeListener(_likeChanged);
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (_loading) {
      _pendingLoad = true;
      return;
    }
    if (_section == _RoomSection.country && _country == null) return;
    setState(() => _loading = true);
    final auth = AuthScope.of(context);
    try {
      final repository = RoomRepository(auth.api, currentUserId: auth.publicId);
      final section = _section;
      final filter = _filter;
      final mineFilter = _mineFilter;
      final country = _country?.code;
      final rooms = await repository.rooms(
        scope: section == _RoomSection.mine ? 'mine' : null,
        filter: section == _RoomSection.explore ? filter : null,
        country: section == _RoomSection.country ? country : null,
      );
      if (mounted) {
        setState(() {
          if (section == _RoomSection.mine) {
            _mine = _merge(rooms, _mine);
          }
          if (section == _RoomSection.explore && filter == _filter) {
            _rooms = _merge(rooms, _rooms);
          }
          if (section == _RoomSection.country && country == _country?.code) {
            _countryRooms = _merge(rooms, _countryRooms);
          }
        });
      }
      if (section == _RoomSection.mine && mineFilter == _MineFilter.recent) {
        final recent = await repository.rooms(scope: 'recent');
        if (mounted) {
          setState(() => _recentRooms = _merge(recent, _recentRooms));
        }
      }
      if (section == _RoomSection.mine && mineFilter == _MineFilter.live) {
        final live = await repository.rooms(filter: 'live');
        if (mounted) setState(() => _liveRooms = _merge(live, _liveRooms));
      }
      final likeRevision = _likeRevision;
      final favorites = await repository.rooms(favorites: true);
      if (mounted && _saving.isEmpty && likeRevision == _likeRevision) {
        setState(() => _favorites = _merge(favorites, _favorites));
      }
    } catch (_) {
      // Pull to refresh gives the user a direct retry when offline.
    } finally {
      if (mounted) setState(() => _loading = false);
      if (_pendingLoad && mounted) {
        _pendingLoad = false;
        unawaited(_load());
      }
    }
  }

  Future<void> _loadCountries() async {
    try {
      final auth = AuthScope.of(context);
      final countries = await RoomRepository(
        auth.api,
        currentUserId: auth.publicId,
      ).countries();
      if (mounted) {
        setState(() {
          _countries = countries;
          if (_country == null) {
            final preferred = auth.roomCountryCode ?? auth.countryCode;
            _country = countries.where((c) => c.code == preferred).firstOrNull;
          } else {
            _country =
                countries.where((c) => c.code == _country!.code).firstOrNull ??
                _country;
          }
        });
        if (_section == _RoomSection.country && _country != null) {
          unawaited(_load());
        }
      }
    } catch (_) {}
  }

  Future<void> _loadBanners(String locale) async {
    try {
      final auth = AuthScope.of(context);
      final banners = await ContentRepository(api: auth.api)
          .roomBanners(locale);
      if (mounted && _bannersLocale == locale) {
        setState(() => _banners = banners);
      }
    } catch (_) {
      // The carousel keeps its current content during a transient outage.
    }
  }

  void _selectSection(_RoomSection section) {
    if (_section == section) {
      if (section == _RoomSection.country) {
        setState(() => _globeTurn++);
        unawaited(_chooseCountry());
      }
      return;
    }
    setState(() {
      _section = section;
      if (section == _RoomSection.country) _globeTurn++;
    });
    if (section == _RoomSection.country && _country == null) {
      unawaited(_chooseCountry());
      return;
    }
    unawaited(_load());
    if (section == _RoomSection.explore) {
      unawaited(_loadBanners(Localizations.localeOf(context).languageCode));
    }
  }

  Future<void> _chooseCountry() async {
    if (_countries.isEmpty) await _loadCountries();
    if (!mounted || _countries.isEmpty) return;
    final selected = await showRoomCountryPicker(
      context,
      _countries,
      showCounts: true,
      selectedCode: _country?.code,
    );
    if (selected == null || !mounted) return;
    final auth = AuthScope.of(context);
    if (selected.code != auth.roomCountryCode) {
      try {
        final response = await auth.api.patch(
          '/profile',
          body: {'room_country_code': selected.code},
        );
        final user = response['user'];
        if (user is! Map<String, dynamic>) {
          throw const FormatException('Missing user');
        }
        await auth.applyProfileUpdate(user);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(AppLocalizations.of(context).errorNetwork)),
          );
        }
        return;
      }
    }
    if (!mounted) return;
    setState(() {
      _country = selected;
      _countryRooms = const [];
    });
    unawaited(_load());
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final rooms = _section == _RoomSection.country ? _countryRooms : _rooms;
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSizes.gutter,
              8,
              12,
              4,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: _sectionTab(l.roomsMine, _RoomSection.mine),
                      ),
                      Expanded(
                        child: _sectionTab(
                          l.roomsExplore,
                          _RoomSection.explore,
                        ),
                      ),
                      Expanded(
                        child: _sectionTab(
                          _country?.name(locale) ?? l.roomsBrowseCountries,
                          _RoomSection.country,
                          icon: _SpinningGlobe(key: ValueKey(_globeTurn)),
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.onCreate != null)
                  IconButton(
                    tooltip: l.createRoomTitle,
                    onPressed: widget.onCreate,
                    icon: const Icon(Icons.add_rounded, size: 24),
                  ),
                IconButton(
                  tooltip: l.searchRooms,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SearchScreen(roomsOnly: true),
                    ),
                  ),
                  icon: const Icon(Icons.search_rounded, size: 24),
                ),
              ],
            ),
          ),
          if (_section == _RoomSection.explore) ...[
            const SizedBox(height: 12),
            _ExploreBanners(banners: _banners, onOpen: _openBanner),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.gutter),
              child: Row(
                children: [
                  for (final (value, label) in [
                    ('recommended', l.roomsRecommended),
                    ('pk', l.roomsPk),
                    ('games', l.roomsGames),
                    ('wedding', l.roomTypeWedding),
                    ('cinema', l.roomTypeCinema),
                    ('courtroom', l.roomTypeCourtroom),
                    ('live', l.roomsLive),
                  ]) ...[
                    ChoiceChip(
                      label: Text(label),
                      selected: _filter == value,
                      onSelected: (_) {
                        setState(() {
                          _filter = value;
                          _rooms = const [];
                        });
                        unawaited(_load());
                      },
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
          ],
          if (_section == _RoomSection.country)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.gutter),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: _chooseCountry,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Text(
                          _country?.flag ?? '🌐',
                          style: const TextStyle(
                            fontSize: 23,
                            fontFamilyFallback: [
                              'Noto Color Emoji',
                              'Segoe UI Emoji',
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _country?.name(
                                  Localizations.localeOf(context).languageCode,
                                ) ??
                                l.roomsChooseCountry,
                            textDirection: _country == null
                                ? null
                                : directionOf(
                                    _country!.name(
                                      Localizations.localeOf(context)
                                          .languageCode,
                                    ),
                                  ),
                            maxLines: 2,
                            textAlign: TextAlign.start,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.search_rounded, size: 20),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 12),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                final languageCode = Localizations.localeOf(context)
                    .languageCode;
                await _loadCountries();
                await _load();
                if (_section == _RoomSection.explore) {
                  await _loadBanners(languageCode);
                }
              },
              child: _section == _RoomSection.mine
                  ? _mineContent(l)
                  : rooms.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        _emptyState(
                          _section == _RoomSection.country
                              ? (_country == null
                                    ? l.roomsCountrySelect
                                    : l.roomsCountryEmpty)
                              : l.roomsExploreEmpty,
                        ),
                      ],
                    )
                  : CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        _roomGrid(rooms),
                        const SliverToBoxAdapter(child: SizedBox(height: 24)),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mineContent(AppLocalizations l) {
    final userId = AuthScope.of(context).publicId;
    final owned = _mine
        .where((room) => userId != null && room.hostId == userId)
        .toList();
    final rooms = switch (_mineFilter) {
      _MineFilter.memberships => _mine,
      _MineFilter.recent => _recentRooms,
      _MineFilter.liked => _favorites,
      _MineFilter.live => _liveRooms.where((room) => room.isLive),
    }.where((room) => userId == null || room.hostId != userId).toList();
    final empty = switch (_mineFilter) {
      _MineFilter.memberships => l.roomsFollowingEmpty,
      _MineFilter.recent => l.roomsRecentEmpty,
      _MineFilter.liked => l.roomsLikedEmpty,
      _MineFilter.live => l.roomsLiveEmpty,
    };

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        if (owned.isNotEmpty) _roomGrid(owned),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.gutter),
              child: Row(
                children: [
                  _mineChip(_MineFilter.memberships, l.roomsFollowing),
                  const SizedBox(width: 8),
                  _mineChip(_MineFilter.recent, l.roomsRecent),
                  const SizedBox(width: 8),
                  _mineChip(
                    _MineFilter.liked,
                    l.roomsLiked,
                    icon: RoomLikeIcon(
                      liked: _mineFilter == _MineFilter.liked,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _mineChip(
                    _MineFilter.live,
                    l.roomLiveBadge,
                    avatar: const Icon(
                      Icons.local_fire_department_rounded,
                      size: 16,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (rooms.isEmpty)
          SliverToBoxAdapter(
            child: _emptyState(empty, showExploreAction: !_loading),
          )
        else
          _roomGrid(rooms),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }

  Widget _mineChip(
    _MineFilter filter,
    String label, {
    Widget? icon,
    Widget? avatar,
  }) => ChoiceChip(
    key: ValueKey('rooms-mine-${filter.name}'),
    tooltip: icon == null ? null : label,
    label: icon == null ? Text(label) : Semantics(label: label, child: icon),
    avatar: avatar,
    selected: _mineFilter == filter,
    showCheckmark: false,
    onSelected: (_) {
      if (_mineFilter == filter) return;
      setState(() => _mineFilter = filter);
      unawaited(_load());
    },
  );

  Widget _emptyState(String message, {bool showExploreAction = false}) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        children: [
          if (_loading)
            const CircularProgressIndicator()
          else ...[
            Icon(
              Icons.meeting_room_outlined,
              size: 34,
              color: AppPalette.of(context).textSecondary,
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            if (showExploreAction) ...[
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => _selectSection(_RoomSection.explore),
                child: Text(l.roomsExploreAction),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _roomGrid(List<Room> rooms) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: AppSizes.gutter),
    sliver: SliverList.builder(
      itemCount: rooms.length,
      itemBuilder: (context, i) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: _RoomCard(
          room: rooms[i],
          onOpen: () => _open(rooms[i]),
          saved: _favorites.any((r) => r.id == rooms[i].id),
          onSave: _saving.contains(rooms[i].id) ? null : () => _save(rooms[i]),
        ),
      ),
    ),
  );

  Widget _sectionTab(String title, _RoomSection section, {Widget? icon}) =>
      InkWell(
        key: ValueKey('rooms-tab-${section.name}'),
        onTap: () => _selectSection(section),
        child: Semantics(
          selected: _section == section,
          child: SizedBox(
            height: 48,
            child: Center(
              child: icon != null
                  ? Tooltip(
                      message: title,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: _section == section
                              ? AppPalette.of(context).surfaceHigh
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: SizedBox(
                          width: 40,
                          height: 38,
                          child: Center(child: icon),
                        ),
                      ),
                    )
                  : Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: _section == section ? 17 : 14,
                        color: _section == section
                            ? AppPalette.of(context).textPrimary
                            : AppPalette.of(context).textSecondary,
                        fontWeight: _section == section
                            ? FontWeight.w800
                            : FontWeight.w500,
                      ),
                    ),
            ),
          ),
        ),
      );

  Future<void> _open(Room room) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => RoomScreen(room: room)));
    if (mounted) unawaited(_load());
  }

  Future<void> _openBanner(HeroBanner banner) async {
    switch (banner.actionType) {
      case 'games':
        await Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            settings: const RouteSettings(name: '/games'),
            builder: (_) => const GamesScreen(),
          ),
        );
      case 'offers':
        await Navigator.of(context).push<void>(
          MaterialPageRoute<void>(builder: (_) => const OffersScreen()),
        );
      case 'url':
        await openHomeUrl(context, banner.actionValue);
      case 'rooms':
        final roomId = banner.actionValue;
        if (roomId != null && RegExp(r'^\d{6}$').hasMatch(roomId)) {
          try {
            final auth = AuthScope.of(context);
            final room = await RoomRepository(
              auth.api,
              currentUserId: auth.publicId,
            ).show(roomId);
            if (mounted) {
              await _open(room);
            }
          } catch (_) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(AppLocalizations.of(context).errorNetwork),
                ),
              );
            }
          }
        } else {
          await Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (_) => const SearchScreen(roomsOnly: true),
            ),
          );
        }
      default:
        await showModalBottomSheet<void>(
          context: context,
          builder: (context) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    banner.title,
                    textDirection: directionOf(banner.title),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  if (banner.subtitle.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      banner.subtitle,
                      textDirection: directionOf(banner.subtitle),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
    }
  }

  Future<void> _save(Room room) async {
    final saved = _favorites.any((r) => r.id == room.id);
    setState(() {
      _likeRevision++;
      _saving.add(room.id);
      _favorites = saved
          ? _favorites.where((r) => r.id != room.id).toList()
          : [..._favorites, room];
    });
    try {
      final auth = AuthScope.of(context);
      await RoomRepository(
        auth.api,
        currentUserId: auth.publicId,
      ).favorite(room.id, !saved);
    } catch (_) {
      if (mounted) {
        setState(
          () => _favorites = saved
              ? [..._favorites, room]
              : _favorites.where((r) => r.id != room.id).toList(),
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).errorNetwork)),
        );
      }
    } finally {
      if (mounted) setState(() => _saving.remove(room.id));
    }
  }
}

class _ExploreBanners extends StatefulWidget {
  const _ExploreBanners({required this.banners, required this.onOpen});
  final List<HeroBanner> banners;
  final ValueChanged<HeroBanner> onOpen;

  @override
  State<_ExploreBanners> createState() => _ExploreBannersState();
}

class _ExploreBannersState extends State<_ExploreBanners> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final banners = widget.banners;
    return SizedBox(
      key: const ValueKey('explore-banner-slider'),
      height: 100,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.gutter),
        child: ArcadeFrame(
          radius: 18,
          banner: true,
          replayKey: (_page, banners.elementAtOrNull(_page)?.imageUrl),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Stack(
              children: [
                if (banners.isEmpty)
                  Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      gradient: AppColors.heroGradient,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.explore_rounded,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l.roomsBrowseFeatured,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  PageView.builder(
                    itemCount: banners.length,
                    onPageChanged: (page) => setState(() => _page = page),
                    itemBuilder: (context, index) {
                      final banner = banners[index];
                      return InkWell(
                        onTap: () => widget.onOpen(banner),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Container(
                              decoration: const BoxDecoration(
                                gradient: AppColors.heroGradient,
                              ),
                            ),
                            if (banner.imageUrl != null)
                              BlurredNetworkImage(
                                url: banner.imageUrl!,
                                fit: BoxFit.cover,
                                error: const BlurredImagePlaceholder(),
                              ),
                            Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    Colors.black.withValues(alpha: 0.78),
                                  ],
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsetsDirectional.fromSTEB(
                                14,
                                10,
                                54,
                                11,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    banner.title,
                                    textDirection: directionOf(banner.title),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                  if (banner.subtitle.isNotEmpty)
                                    Text(
                                      banner.subtitle,
                                      textDirection: directionOf(
                                        banner.subtitle,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                if (banners.length > 1)
                  PositionedDirectional(
                    end: 12,
                    bottom: 10,
                    child: Row(
                      children: [
                        for (var i = 0; i < banners.length; i++)
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            width: i == _page ? 16 : 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: i == _page ? Colors.white : Colors.white54,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoomCard extends StatelessWidget {
  const _RoomCard({
    required this.room,
    required this.saved,
    required this.onOpen,
    this.onSave,
  });

  final Room room;
  final bool saved;
  final VoidCallback? onSave;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final gradient =
        AppColors.avatarGradients[room.id.hashCode.abs() %
            AppColors.avatarGradients.length];

    return Material(
      color: AppPalette.of(context).surfaceAlt,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        button: true,
        label: '${room.name}, ${l.roomInvitationJoin}',
        explicitChildNodes: true,
        child: InkWell(
          key: ValueKey('room-open-${room.id}'),
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: SizedBox(
                    width: 76,
                    height: 76,
                    child: room.imageUrl == null
                        ? DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(colors: gradient),
                            ),
                            child: const Icon(
                              Icons.graphic_eq_rounded,
                              size: 30,
                            ),
                          )
                        : BlurredNetworkImage(
                            url: room.imageUrl!,
                            fit: BoxFit.cover,
                            error: ColoredBox(
                              color: AppPalette.of(context).surfaceHigh,
                              child: Icon(Icons.graphic_eq_rounded),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        room.name,
                        textDirection: directionOf(room.name),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: kFontFamily,
                          fontFamilyFallback: kFontFallback,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppPalette.of(context).textPrimary,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        (room.description ?? '').isEmpty
                            ? l.roomNoDescription
                            : room.description!,
                        textDirection: directionOf(room.description ?? ''),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppPalette.of(context).textSecondary,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Row(
                        children: [
                          if (room.countryCode != null) ...[
                            Text(
                              String.fromCharCodes(
                                room.countryCode!.toUpperCase().codeUnits.map(
                                  (unit) => unit + 127397,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          if (room.isLive) ...[
                            Icon(
                              Icons.local_fire_department_rounded,
                              size: room.memberCount >= 25 ? 18 : 14,
                              color: room.memberCount >= 50
                                  ? AppColors.danger
                                  : room.memberCount >= 10
                                  ? AppColors.warning
                                  : AppColors.gold,
                              semanticLabel: l.roomLiveBadge,
                            ),
                            const SizedBox(width: 5),
                          ],
                          if (room.requiresPin) ...[
                            Icon(
                              Icons.lock_outline_rounded,
                              size: 13,
                              color: AppPalette.of(context).textSecondary,
                              semanticLabel: l.roomPinProtected,
                            ),
                            const SizedBox(width: 5),
                          ],
                          Icon(
                            Icons.people_outline_rounded,
                            size: 13,
                            color: AppPalette.of(context).textSecondary,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${room.memberCount}',
                            style: TextStyle(
                              fontFamily: kFontFamily,
                              fontFamilyFallback: kFontFallback,
                              fontSize: 11,
                              color: AppPalette.of(context).textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (!room.members.any((u) => u.isMe && u.isHost) &&
                    room.hostId != AuthScope.maybeOf(context)?.publicId)
                  RoomLikeButton(
                    key: ValueKey('room-like-${room.id}'),
                    liked: saved,
                    onPressed: onSave,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SpinningGlobe extends StatelessWidget {
  const _SpinningGlobe({super.key});

  @override
  Widget build(BuildContext context) {
    const faces = ['🌍', '🌎', '🌏', '🌍'];
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 3),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 960),
        builder: (context, value, _) {
          final face = value.round().clamp(0, faces.length - 1);
          return Transform.scale(
            scaleX: 1 - .48 * (face - value).abs(),
            child: Text(
              faces[face],
              style: const TextStyle(
                fontSize: 23,
                fontFamilyFallback: ['Noto Color Emoji', 'Segoe UI Emoji'],
              ),
            ),
          );
        },
      ),
    );
  }
}
