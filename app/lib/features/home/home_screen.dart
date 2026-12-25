import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../widgets/game_motion.dart';
import '../../widgets/arcade_motion.dart';
import '../../widgets/arcade_frame.dart';
import '../../core/theme/app_theme.dart';
import '../../data/mock_data.dart';
import '../../data/content_repository.dart';
import '../../data/models.dart';
import '../../data/notification_repository.dart';
import '../../data/room_repository.dart';
import '../../data/social_repository.dart';
import '../../data/wallet_repository.dart';
import '../../data/room_country.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common.dart';
import '../../widgets/room_thumbnail.dart';
import '../../widgets/blurred_network_image.dart';
import '../rooms/room_screen.dart';
import '../auth/auth_controller.dart';
import '../notifications/notifications_screen.dart';
import '../rankings/rankings_screen.dart';
import '../search/search_screen.dart';
import '../games/games_screen.dart';
import '../create/create_room_screen.dart';
import '../profile/add_friend_screen.dart';
import '../profile/public_profile_screen.dart';
import '../profile/daily_missions_screen.dart';
import '../profile/wallet_screen.dart';
import 'daily_login_reward_dialog.dart';
import 'offers_screen.dart';
import 'home_links.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onSeeAllGames,
    required this.onVoiceRooms,
    this.onProfile,
    this.active = true,
  });

  final VoidCallback onSeeAllGames;
  final VoidCallback onVoiceRooms;
  final VoidCallback? onProfile;
  final bool active;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _fallback = MockRepository();
  final _content = ContentRepository();
  AppUser? _account;
  int? _gold;
  int _balanceRevision = 0;
  int _accountRequest = 0;
  int _peopleRequest = 0;
  List<HeroBanner>? _banners;
  List<Room>? _rooms;
  bool _roomsLoadFailed = false;
  List<AppUser> _friends = const [];
  List<FriendSuggestion> _suggestions = const [];
  final Set<String> _requestedFriends = {};
  final Set<String> _sendingFriendRequests = {};
  String? _loadedLocale;
  int _unreadNotifications = 0;
  Timer? _roomRefreshTimer;
  Timer? _notificationRefreshTimer;
  Timer? _suggestionRefreshTimer;

  @override
  void initState() {
    super.initState();
    RoomRepository.membershipChanges.addListener(_membershipChanged);
    WalletRepository.balanceChanges.addListener(_balanceChanged);
    SocialRepository.friendshipChanges.addListener(_refreshFriends);
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      unawaited(_loadAccount());
      unawaited(_loadPeople());
    }
  }

  void _balanceChanged() {
    final update = WalletRepository.balanceChanges.value;
    if (!mounted ||
        update == null ||
        update.userId != AuthScope.of(context).publicId) {
      return;
    }
    setState(() {
      _balanceRevision++;
      _gold = update.balance;
    });
  }

  Future<void> _loadAccount() async {
    final auth = AuthScope.of(context);
    final userId = auth.publicId;
    if (auth.token == null || userId == null) return;
    final request = ++_accountRequest;
    final revision = _balanceRevision;
    try {
      final response = await auth.api.get('/me');
      final user = response['user'];
      if (!mounted ||
          request != _accountRequest ||
          auth.publicId != userId ||
          user is! Map<String, dynamic>) {
        return;
      }
      setState(() {
        _account = AppUser.fromJson(user);
        if (revision == _balanceRevision) {
          _gold = (user['coin_balance'] as num?)?.toInt();
        }
      });
    } catch (_) {
      // Keep the last confirmed identity and balance.
    }
  }

  void _membershipChanged() {
    final room = RoomRepository.membershipChanges.value;
    if (!mounted || room == null || _rooms == null) return;
    setState(
      () => _rooms = [for (final r in _rooms!) r.id == room.id ? room : r],
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context).languageCode;
    if (_loadedLocale == locale) return;
    _loadedLocale = locale;
    _banners = _fallback.banners(AppLocalizations.of(context));
    unawaited(_loadBanners(locale));
    unawaited(_loadAccount());
    unawaited(_loadRooms());
    unawaited(_loadPeople());
    unawaited(_loadNotifications());
    _roomRefreshTimer ??= Timer.periodic(
      const Duration(seconds: 10),
      (_) => unawaited(_loadRooms()),
    );
    _notificationRefreshTimer ??= Timer.periodic(
      const Duration(seconds: 5),
      (_) => unawaited(_loadNotifications()),
    );
    _suggestionRefreshTimer ??= Timer.periodic(
      const Duration(seconds: 30),
      (_) => unawaited(_loadPeople()),
    );
  }

  void _refreshFriends() {
    if (widget.active) unawaited(_loadPeople());
  }

  Future<void> _loadPeople() async {
    final request = ++_peopleRequest;
    final repository = SocialRepository(AuthScope.of(context).api);
    try {
      final friends = await repository.friends();
      friends.sort((a, b) => _friendPriority(b).compareTo(_friendPriority(a)));
      if (mounted && request == _peopleRequest) {
        setState(() => _friends = friends);
      }
    } catch (_) {
      // Keep the last known friends while the connection is unavailable.
    }
    try {
      final suggestions = await repository.peopleSuggestions();
      if (mounted && request == _peopleRequest) {
        setState(() => _suggestions = suggestions);
      }
    } catch (_) {
      // Never substitute fake people for an unavailable discovery service.
    }
  }

  int _friendPriority(AppUser friend) {
    if (!friend.isOnline) return 0;
    return friend.roomId == null ? 1 : 2;
  }

  Future<void> _addSuggestedFriend(AppUser user) async {
    if (_friends.any((friend) => friend.id == user.id) ||
        _requestedFriends.contains(user.id) ||
        _sendingFriendRequests.contains(user.id)) {
      return;
    }
    setState(() => _sendingFriendRequests.add(user.id));
    try {
      await SocialRepository(AuthScope.of(context).api)
          .sendFriendRequest(user.id);
      if (mounted) {
        setState(() => _requestedFriends.add(user.id));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).socialRequestSent),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context).socialRequestUnavailable,
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sendingFriendRequests.remove(user.id));
    }
  }

  Future<void> _openFriendRoom(AppUser user) async {
    if (user.roomId == null) return;
    try {
      final auth = AuthScope.of(context);
      final room = await RoomRepository(
        auth.api,
        currentUserId: auth.publicId,
      ).show(user.roomId!);
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(builder: (_) => RoomScreen(room: room)),
      );
      if (mounted) {
        await _loadRooms();
        await _loadPeople();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).roomLinkUnavailable),
          ),
        );
      }
    }
  }

  Future<void> _openPersonProfile(AppUser user) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => PublicProfileScreen(userId: user.id),
      ),
    );
    if (mounted) await _loadPeople();
  }

  Future<void> _seeAllPeople() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const AddFriendScreen()),
    );
    if (mounted) await _loadPeople();
  }

  Future<void> _loadNotifications() async {
    try {
      final feed = await NotificationRepository(AuthScope.of(context).api)
          .load();
      if (mounted) setState(() => _unreadNotifications = feed.unreadCount);
    } catch (_) {}
  }

  Future<void> _openNotifications() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const NotificationsScreen()),
    );
    if (mounted) await _loadNotifications();
  }

  Future<void> _loadRooms() async {
    final auth = AuthScope.of(context);
    if (_rooms == null && _roomsLoadFailed) {
      setState(() => _roomsLoadFailed = false);
    }
    try {
      final rooms = await RoomRepository(
        auth.api,
        currentUserId: auth.publicId,
      ).rooms();
      if (mounted) {
        setState(() {
          _roomsLoadFailed = false;
          _rooms = [
            for (final room in rooms)
              _rooms
                      ?.where(
                        (r) =>
                            r.id == room.id &&
                            r.stateVersion > room.stateVersion,
                      )
                      .firstOrNull ??
                  room,
          ];
        });
      }
    } catch (_) {
      if (mounted && _rooms == null) {
        setState(() => _roomsLoadFailed = true);
      }
    }
  }

  Future<void> _loadBanners(String locale) async {
    try {
      final banners = await _content.banners(locale);
      if (!mounted || _loadedLocale != locale || banners.isEmpty) return;
      setState(() => _banners = banners);
    } catch (_) {
      // The translated built-in banners remain visible while offline.
    }
  }

  void _openParty() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      settings: const RouteSettings(name: '/games'),
      builder: (_) => const GamesScreen(initialFilter: CatalogFilter.party),
    ),
  );

  void _openOffers() =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const OffersScreen()));

  void _openBanner(HeroBanner banner) {
    switch (banner.actionType) {
      case 'games':
        widget.onSeeAllGames();
      case 'rooms':
        widget.onVoiceRooms();
      case 'party':
        _openParty();
      case 'offers':
        _openOffers();
      case 'create':
        unawaited(_createRoom());
      case 'url':
        unawaited(openHomeUrl(context, banner.actionValue));
      default:
        showModalBottomSheet<void>(
          context: context,
          builder: (_) => SafeArea(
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
                  const SizedBox(height: 12),
                  Text(
                    banner.subtitle,
                    textDirection: directionOf(banner.subtitle),
                  ),
                ],
              ),
            ),
          ),
        );
    }
  }

  Future<void> _createRoom() async {
    final room = await Navigator.of(context).push<Room>(
      MaterialPageRoute<Room>(builder: (_) => const CreateRoomScreen()),
    );
    if (!mounted || room == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => RoomScreen(room: room)),
    );
    if (mounted) await _loadRooms();
  }

  @override
  void dispose() {
    RoomRepository.membershipChanges.removeListener(_membershipChanged);
    WalletRepository.balanceChanges.removeListener(_balanceChanged);
    SocialRepository.friendshipChanges.removeListener(_refreshFriends);
    _roomRefreshTimer?.cancel();
    _notificationRefreshTimer?.cancel();
    _suggestionRefreshTimer?.cancel();
    _content.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = AuthScope.of(context);
    final friendIds = _friends.map((friend) => friend.id).toSet();
    final otherPeople = _suggestions
        .where((suggestion) => !friendIds.contains(suggestion.user.id))
        .toList();

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _HomeHeader(
            account:
                _account ??
                AppUser(id: auth.publicId ?? '', name: auth.name ?? ''),
            gold: _gold,
            onProfile: widget.onProfile,
            onWallet: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const WalletScreen()),
            ),
            unreadNotifications: _unreadNotifications,
            onNotifications: _openNotifications,
            onRankings: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const RankingsScreen()),
            ),
            onSearch: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SearchScreen()),
            ),
          ),
          const SizedBox(height: AppSizes.gapL),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 16),
            child: MissionSky(
              child: Material(
                type: MaterialType.transparency,
                child: ListTile(
                  key: const ValueKey('home-daily-missions'),
                  contentPadding: const EdgeInsetsDirectional.only(
                    start: 73,
                    end: 10,
                  ),
                  horizontalTitleGap: 6,
                  textColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  title: Text(
                    l10n.dailyTitle,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    l10n.dailySubtitle,
                    style: const TextStyle(fontSize: 11),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white,
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const DailyMissionsScreen(),
                    ),
                  ),
                ),
              ),
            ),
          ),
          _HeroCarousel(
            banners: _banners ?? _fallback.banners(l10n),
            onOpen: _openBanner,
          ),
          if (_friends.isNotEmpty) ...[
            const SizedBox(height: AppSizes.gapL),
            SectionHeader(
              title: l10n.homeFriendsQuick,
              onSeeAll: _seeAllPeople,
            ),
            _HomeFriendsRail(
              friends: _friends.take(8).toList(),
              onProfile: _openPersonProfile,
              onJoin: _openFriendRoom,
            ),
          ],
          const SizedBox(height: AppSizes.gapXl),
          _CategoryRow(
            categories: _fallback.categories(l10n),
            onVoiceRooms: widget.onVoiceRooms,
            onGames: widget.onSeeAllGames,
            onParty: _openParty,
            onEvents: _openOffers,
          ),
          const SizedBox(height: AppSizes.gapXl),
          SectionHeader(
            title: l10n.sectionPopularGames,
            onSeeAll: widget.onSeeAllGames,
          ),
          const _PopularGamesRail(
            games: [
              CatalogGame.pool,
              CatalogGame.ludo,
              CatalogGame.spy,
              CatalogGame.truth,
            ],
          ),
          const SizedBox(height: AppSizes.gapXl),
          SectionHeader(title: l10n.homeFindFriends, onSeeAll: _seeAllPeople),
          _PeopleHeading(title: l10n.homeYourFriends),
          if (_friends.isEmpty)
            _PeopleEmpty(message: l10n.socialEmptyFriends)
          else
            for (final friend in _friends.take(3)) ...[
              _HomePersonCard(
                key: ValueKey('home-friend-${friend.id}'),
                user: friend,
                isFriend: true,
                onProfile: () => _openPersonProfile(friend),
                onAction: friend.roomId == null
                    ? null
                    : () => _openFriendRoom(friend),
              ),
              const SizedBox(height: AppSizes.gapM),
            ],
          _PeopleHeading(title: l10n.homeOtherPeople),
          if (otherPeople.isEmpty)
            _PeopleEmpty(message: l10n.homeOtherPeopleEmpty)
          else
            for (final suggestion in otherPeople.take(3)) ...[
              _HomePersonCard(
                key: ValueKey('home-other-person-${suggestion.user.id}'),
                user: suggestion.user,
                countryCode: suggestion.countryCode,
                roomName: suggestion.roomName,
                requested: _requestedFriends.contains(suggestion.user.id),
                sending: _sendingFriendRequests.contains(suggestion.user.id),
                onProfile: () => _openPersonProfile(suggestion.user),
                onAction: () => _addSuggestedFriend(suggestion.user),
              ),
              const SizedBox(height: AppSizes.gapM),
            ],
          const SizedBox(height: AppSizes.gapXl),
          SectionHeader(title: l10n.sectionRecommendedRooms),
          if (_rooms == null)
            _HomeRoomsStatus(
              message: _roomsLoadFailed
                  ? l10n.homeRoomsUnavailable
                  : l10n.homeRoomsLoading,
              loading: !_roomsLoadFailed,
              onRetry: _roomsLoadFailed ? _loadRooms : null,
            )
          else if (_rooms!.isEmpty)
            _HomeRoomsStatus(message: l10n.homeRoomsEmpty)
          else
            for (final room in _rooms!) ...[
              _RoomRow(room: room, onReturn: _loadRooms),
              const SizedBox(height: AppSizes.gapM),
            ],
        ],
      ),
    );
  }
}

class _HomeRoomsStatus extends StatelessWidget {
  const _HomeRoomsStatus({
    required this.message,
    this.loading = false,
    this.onRetry,
  });

  final String message;
  final bool loading;
  final Future<void> Function()? onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSizes.gutter),
    child: Material(
      color: AppPalette.of(context).surfaceAlt,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (loading) ...[
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(height: 12),
            ],
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: AppPalette.of(context).textSecondary),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => unawaited(onRetry!()),
                child: Text(AppLocalizations.of(context).homeRoomsRetry),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class _PeopleHeading extends StatelessWidget {
  const _PeopleHeading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(
      AppSizes.gutter,
      6,
      AppSizes.gutter,
      10,
    ),
    child: Text(title, style: Theme.of(context).textTheme.titleMedium),
  );
}

class _PeopleEmpty extends StatelessWidget {
  const _PeopleEmpty({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSizes.gutter),
    child: Text(
      message,
      style: TextStyle(
        color: AppPalette.of(context).textSecondary,
        fontSize: 13,
      ),
    ),
  );
}

class _HomePersonCard extends StatelessWidget {
  const _HomePersonCard({
    super.key,
    required this.user,
    this.isFriend = false,
    required this.onProfile,
    this.onAction,
    this.countryCode,
    this.roomName,
    this.requested = false,
    this.sending = false,
  });

  final AppUser user;
  final bool isFriend;
  final VoidCallback onProfile;
  final VoidCallback? onAction;
  final String? countryCode;
  final String? roomName;
  final bool requested;
  final bool sending;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.gutter),
      child: Material(
        color: AppPalette.of(context).surfaceAlt,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 10),
          child: Row(
            children: [
              InkWell(
                onTap: onProfile,
                customBorder: const CircleBorder(),
                child: AvatarCircle(
                  user: user,
                  size: 52,
                  showPresence: isFriend,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: InkWell(
                  onTap: onProfile,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        textDirection: directionOf(user.name),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isFriend
                            ? (user.isOnline ? l.friendOnline : l.friendOffline)
                            : '${countryCode == null ? '🌐' : RoomCountry(code: countryCode!, nameEn: '', nameAr: '', roomCount: 0).flag}  ·  ${l.homeFriendLevel(user.level)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppPalette.of(context).textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      if ((isFriend ? user.roomName : roomName) case final name?
                          when name.isNotEmpty)
                        Text(
                          name,
                          textDirection: directionOf(name),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppPalette.of(context).textTertiary,
                            fontSize: 11,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (onAction != null)
                FilledButton.icon(
                  key: ValueKey(
                    isFriend
                        ? 'home-friend-join-${user.id}'
                        : 'home-friend-add-${user.id}',
                  ),
                  onPressed: requested || sending ? null : onAction,
                  icon: Icon(
                    isFriend
                        ? Icons.graphic_eq_rounded
                        : Icons.person_add_alt_1_rounded,
                    size: 16,
                  ),
                  label: Text(
                    isFriend
                        ? l.homeFriendJoin
                        : requested
                        ? l.socialRequested
                        : l.socialAddFriend,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- header

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.account,
    required this.gold,
    required this.onProfile,
    required this.onWallet,
    required this.unreadNotifications,
    required this.onNotifications,
    required this.onRankings,
    required this.onSearch,
  });

  final AppUser account;
  final int? gold;
  final VoidCallback? onProfile;
  final VoidCallback onWallet;
  final int unreadNotifications;
  final VoidCallback onNotifications;
  final VoidCallback onRankings;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final palette = AppPalette.of(context);
    final formats = NumberFormat.decimalPattern(l.localeName);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 12, 0),
      child: Row(
        children: [
          Tooltip(
            message: l.navProfile,
            child: InkResponse(
              key: const ValueKey('home-account-avatar'),
              onTap: onProfile,
              radius: 24,
              child: AvatarCircle(user: account, size: 44),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Tooltip(
                message: l.walletTitle,
                child: Material(
                  color: palette.surfaceHigh,
                  borderRadius: BorderRadius.circular(26),
                  child: InkWell(
                    key: const ValueKey('home-gold-wallet'),
                    onTap: onWallet,
                    borderRadius: BorderRadius.circular(26),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 9,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const GoldSymbol(size: 20),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              gold == null ? '—' : formats.format(gold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.add_rounded,
                            size: 16,
                            color: palette.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          _HeaderIcon(
            icon: Icons.emoji_events_outlined,
            label: l.rankingsTitle,
            onTap: onRankings,
          ),
          _HeaderIcon(
            icon: Icons.search_rounded,
            label: l.searchTitle,
            onTap: onSearch,
          ),
          _HeaderIcon(
            icon: Icons.notifications_none_rounded,
            label: l.notificationsTitle,
            hasDot: unreadNotifications > 0,
            onTap: onNotifications,
          ),
        ],
      ),
    );
  }
}

class _HeaderIcon extends StatelessWidget {
  const _HeaderIcon({
    required this.icon,
    required this.label,
    this.hasDot = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final bool hasDot;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: InkResponse(
        onTap: onTap,
        radius: 22,
        child: SizedBox(
          width: 40,
          height: 44,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(icon, size: 22, color: AppPalette.of(context).textPrimary),
              if (hasDot)
                const PositionedDirectional(
                  top: 8,
                  end: 8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.danger,
                      shape: BoxShape.circle,
                    ),
                    child: SizedBox.square(dimension: 8),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeFriendsRail extends StatelessWidget {
  const _HomeFriendsRail({
    required this.friends,
    required this.onProfile,
    required this.onJoin,
  });

  final List<AppUser> friends;
  final ValueChanged<AppUser> onProfile;
  final ValueChanged<AppUser> onJoin;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final palette = AppPalette.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.gutter,
        vertical: 5,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final friend in friends)
            Padding(
              key: ValueKey(friend.id),
              padding: const EdgeInsetsDirectional.only(end: 12),
              child: SizedBox(
                width: 72,
                child: InkWell(
                  key: ValueKey('home-quick-friend-${friend.id}'),
                  borderRadius: BorderRadius.circular(14),
                  onTap: friend.isOnline && friend.roomId != null
                      ? () => onJoin(friend)
                      : () => onProfile(friend),
                  child: Column(
                    children: [
                      if (friend.isOnline && friend.roomId != null)
                        ArcadeAccent(
                          tint: AppColors.accent,
                          orbit: true,
                          child: AvatarCircle(
                            user: friend,
                            size: 47,
                            ringColor: AppColors.accent,
                            showPresence: true,
                          ),
                        )
                      else
                        AvatarCircle(
                          user: friend,
                          size: 47,
                          ringColor: friend.isOnline
                              ? AppColors.accent
                              : palette.divider,
                          ringWidth: 2,
                          showPresence: true,
                        ),
                      const SizedBox(height: 6),
                      Text(
                        friend.name,
                        textDirection: directionOf(friend.name),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (friend.isOnline && friend.roomId != null)
                        Text(
                          l.roomGameJoin,
                          style: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ hero

class _HeroCarousel extends StatefulWidget {
  const _HeroCarousel({required this.banners, required this.onOpen});

  final List<HeroBanner> banners;
  final ValueChanged<HeroBanner> onOpen;

  @override
  State<_HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<_HeroCarousel> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          // The mockup's 168 fits English exactly and clips Arabic: Cairo's
          // line metrics are taller than Inter's, and translated copy is rarely
          // the same length. Sized for the tallest script instead — English
          // just gets a little more air under the button.
          height: 196,
          child: PageView.builder(
            controller: _controller,
            itemCount: widget.banners.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (context, i) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.gutter),
              child: ArcadeFrame(
                radius: AppSizes.cardRadius,
                banner: true,
                active: i == _page,
                replayKey:
                    widget.banners[i].imageUrl ?? widget.banners[i].title,
                child: _HeroCard(
                  banner: widget.banners[i],
                  onTap: () => widget.onOpen(widget.banners[i]),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < widget.banners.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _page ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: i == _page
                      ? AppPalette.of(context).textPrimary
                      : AppPalette.of(context).textTertiary,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.banner, required this.onTap});

  final HeroBanner banner;
  final VoidCallback onTap;

  Widget _art() => Image.asset(
    'assets/home/${banner.actionType == 'rooms' || banner.actionType == 'create'
        ? 'banner-rooms'
        : banner.actionType == 'party'
        ? 'truth'
        : 'banner-games'}.png',
    fit: BoxFit.cover,
    matchTextDirection: true,
  );

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSizes.cardRadius),
      child: Container(
        decoration: const BoxDecoration(gradient: AppColors.heroGradient),
        child: Stack(
          children: [
            Positioned.fill(child: _art()),
            if (banner.imageUrl case final imageUrl?)
              Positioned.fill(
                child: BlurredNetworkImage(
                  url: imageUrl,
                  fit: BoxFit.cover,
                  placeholder: _art(),
                  error: _art(),
                ),
              ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.centerStart,
                    end: AlignmentDirectional.centerEnd,
                    colors: [
                      AppColors.bg.withValues(alpha: .72),
                      AppColors.bg.withValues(alpha: .08),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Flexible with maxLines is the safety net for a language
                  // longer than any tested here — it ellipsises rather than
                  // throwing an overflow. The card is sized so it should never
                  // actually trigger.
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            banner.title,
                            textDirection: directionOf(banner.title),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: kFontFamily,
                              fontFamilyFallback: kFontFallback,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              height: 1.15,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Flexible(
                          child: Text(
                            banner.subtitle,
                            textDirection: directionOf(banner.subtitle),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: kFontFamily,
                              fontFamilyFallback: kFontFallback,
                              fontSize: 12,
                              height: 1.35,
                              color: Colors.white.withValues(alpha: 0.75),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ArcadeFrame(
                    radius: 999,
                    tint: AppColors.gold,
                    step: 2,
                    child: FilledButton(
                      onPressed: onTap,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(banner.cta),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------- categories

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.categories,
    required this.onVoiceRooms,
    required this.onGames,
    required this.onParty,
    required this.onEvents,
  });

  final List<HomeCategory> categories;
  final VoidCallback onVoiceRooms;
  final VoidCallback onGames;
  final VoidCallback onParty;
  final VoidCallback onEvents;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.gutter),
      child: Row(
        children: [
          for (var i = 0; i < categories.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: PressFeedback(
                child: ArcadeFrame(
                  radius: AppSizes.tileRadius,
                  tint: categories[i].color,
                  step: i,
                  child: _CategoryTile(
                    category: categories[i],
                    onTap: i == 0
                        ? onGames
                        : i == 1
                        ? onVoiceRooms
                        : i == 2
                        ? onParty
                        : onEvents,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.category, this.onTap});

  final HomeCategory category;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppPalette.of(context).surface,
      borderRadius: BorderRadius.circular(AppSizes.tileRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              Icon(category.icon, size: 24, color: category.color),
              const SizedBox(height: 8),
              Text(
                category.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: kFontFamily,
                  fontFamilyFallback: kFontFallback,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppPalette.of(context).textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------------- popular games

class _PopularGamesRail extends StatelessWidget {
  const _PopularGamesRail({required this.games});

  final List<CatalogGame> games;

  @override
  Widget build(BuildContext context) {
    // 118 tile + label + player count. Inter's line metrics need ~179; do not
    // trim this further without re-running the widget tests.
    return SizedBox(
      height: 200,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.gutter),
        itemCount: games.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, i) => _PopularGameCard(game: games[i]),
      ),
    );
  }
}

class _PopularGameCard extends StatelessWidget {
  const _PopularGameCard({required this.game});

  final CatalogGame game;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 118,
      child: PressFeedback(
        glow: true,
        child: InkWell(
          key: ValueKey('home-game-${game.name}'),
          borderRadius: BorderRadius.circular(AppSizes.tileRadius),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              settings: const RouteSettings(name: '/games'),
              builder: (_) => GamesScreen(game: game),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ArcadeFrame(
                radius: AppSizes.tileRadius,
                step: game.index % 4,
                tint: AppColors.gold,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppSizes.tileRadius),
                  child: Image.asset(
                    'assets/home/${game.name}.png',
                    width: 118,
                    height: 118,
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                game.title(AppLocalizations.of(context)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: kFontFamily,
                  fontFamilyFallback: kFontFallback,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppPalette.of(context).textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                game.players(AppLocalizations.of(context)),
                style: TextStyle(
                  fontFamily: kFontFamily,
                  fontFamilyFallback: kFontFallback,
                  fontSize: 11,
                  color: AppPalette.of(context).textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------- room rows

class _RoomRow extends StatelessWidget {
  const _RoomRow({required this.room, required this.onReturn});

  final Room room;
  final Future<void> Function() onReturn;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.gutter),
      child: Material(
        color: AppPalette.of(context).surfaceAlt,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () async {
            await Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => RoomScreen(room: room)),
            );
            await onReturn();
          },
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                RoomThumbnail(
                  key: ValueKey('home-room-thumbnail-${room.id}'),
                  room: room,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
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
                          fontWeight: FontWeight.w600,
                          color: AppPalette.of(context).textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          AvatarStack(users: room.members, size: 20),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.person_rounded,
                            size: 12,
                            color: AppPalette.of(context).textSecondary,
                          ),
                          const SizedBox(width: 2),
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
                const SizedBox(width: 8),
                CountPill(label: room.language, dense: true),
                const SizedBox(width: 8),
                Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.primary, Color(0xFF9B6DFF)],
                    ),
                  ),
                  child: const Icon(
                    Icons.graphic_eq_rounded,
                    color: Colors.white,
                    size: 18,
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
