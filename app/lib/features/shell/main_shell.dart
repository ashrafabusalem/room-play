import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../data/direct_message_repository.dart';
import '../../data/engagement_repository.dart';
import '../../data/models.dart';
import '../../data/room_repository.dart';
import '../../data/notification_repository.dart';
import '../../data/social_request_realtime.dart';
import '../../data/social_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../../widgets/arcade_motion.dart';
import '../../widgets/blurred_network_image.dart';
import '../../widgets/common.dart';
import '../create/create_screen.dart';
import '../create/create_room_screen.dart';
import '../games/games_screen.dart';
import '../home/home_screen.dart';
import '../home/daily_login_reward_dialog.dart';
import '../messages/messages_screen.dart';
import '../moments/moments_screen.dart';
import '../notifications/notifications_screen.dart';
import '../profile/profile_screen.dart';
import '../rooms/rooms_screen.dart';
import '../rooms/room_screen.dart';
import '../rooms/room_membership_invitation_dialog.dart';
import '../auth/auth_controller.dart';

/// Bottom-nav container: Home · Rooms · Moments · Messages · Profile.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _index = 0;
  late final PageController _pages = PageController();
  int _roomsVersion = 0;
  int _messagesVersion = 0;
  int _profileVersion = 0;
  int _unread = 0;
  Timer? _invitationTimer;
  Timer? _notificationTimer;
  Timer? _relationshipTimer;
  Timer? _friendRequestTimer;
  Timer? _presenceTimer;
  SocialRequestRealtime? _socialRequestRealtime;
  bool _presenceInFlight = false;
  bool _invitationOpen = false;
  bool _checkingInvitations = false;
  bool _checkingNotifications = false;
  bool _checkingRelationships = false;
  bool _relationshipPopupOpen = false;
  bool _checkingFriendRequests = false;
  bool _friendRequestPopupOpen = false;
  bool _checkingDailyReward = false;
  DateTime? _dailyRewardResetsAt;
  final Set<String> _handledInvitations = {};
  final Set<String> _handledRelationshipRequests = {};
  final Set<String> _handledFriendRequests = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      _startPresence();
      unawaited(_checkDailyReward());
    }
    unawaited(_refreshUnread());
    _invitationTimer ??= Timer.periodic(
      const Duration(seconds: 5),
      (_) => unawaited(_checkInvitations()),
    );
    unawaited(_checkInvitations());
    _notificationTimer ??= Timer.periodic(
      const Duration(seconds: 5),
      (_) => unawaited(_checkNotifications()),
    );
    unawaited(_checkNotifications());
    _relationshipTimer ??= Timer.periodic(
      const Duration(seconds: 5),
      (_) => unawaited(_checkRelationshipRequests()),
    );
    unawaited(_checkRelationshipRequests());
    _friendRequestTimer ??= Timer.periodic(
      const Duration(seconds: 5),
      (_) => unawaited(_checkFriendRequests()),
    );
    unawaited(_checkFriendRequests());
    _startSocialRequestRealtime();
  }

  Future<void> _checkDailyReward() async {
    final auth = AuthScope.maybeOf(context);
    final token = auth?.token;
    final userId = auth?.publicId;
    if (token == null ||
        userId == null ||
        _checkingDailyReward ||
        (_dailyRewardResetsAt?.isAfter(DateTime.now()) ?? false)) {
      return;
    }
    _checkingDailyReward = true;
    try {
      final feed = await EngagementRepository(
        auth!.api,
        userId: userId,
      ).claim('check_in');
      if (!mounted || auth.token != token) return;
      _dailyRewardResetsAt = feed.resetsAt;
      if (feed.awardedGold <= 0) return;

      if (_index == 0 &&
          ModalRoute.of(context)?.isCurrent == true &&
          !_invitationOpen &&
          !_friendRequestPopupOpen &&
          !_relationshipPopupOpen &&
          (WidgetsBinding.instance.lifecycleState == null ||
              WidgetsBinding.instance.lifecycleState ==
                  AppLifecycleState.resumed)) {
        await showDialog<void>(
          context: context,
          builder: (_) => DailyLoginRewardDialog(
            gold: feed.awardedGold,
            streak: feed.streak,
          ),
        );
      } else {
        final l = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l.dailyLoginRewardAdded(feed.awardedGold))),
        );
      }
    } catch (_) {
      // Retry on the next foreground entry if the claim could not be confirmed.
    } finally {
      _checkingDailyReward = false;
    }
  }

  void _startSocialRequestRealtime() {
    if (_socialRequestRealtime != null) return;
    final auth = AuthScope.maybeOf(context);
    if (auth?.token == null || auth!.publicId == null) return;
    final realtime = SocialRequestRealtime(
      api: auth.api,
      token: auth.token!,
      currentUserId: auth.publicId!,
    );
    _socialRequestRealtime = realtime;
    unawaited(
      realtime
          .listen(
            onRelationshipRequest: () =>
                unawaited(_checkRelationshipRequests()),
            onFriendRequest: () => unawaited(_checkFriendRequests()),
          )
          .catchError((Object _) {
            // The regular foreground poll covers unavailable realtime connections.
          }),
    );
  }

  Future<void> _checkFriendRequests() async {
    if (_checkingFriendRequests ||
        _friendRequestPopupOpen ||
        _relationshipPopupOpen ||
        _invitationOpen ||
        !mounted) {
      return;
    }
    if (WidgetsBinding.instance.lifecycleState != null &&
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    final auth = AuthScope.maybeOf(context);
    if (auth?.token == null) return;
    _checkingFriendRequests = true;
    try {
      final repository = SocialRepository(auth!.api);
      final requests = await repository.friendRequests();
      if (!mounted || _relationshipPopupOpen || _invitationOpen) return;
      final pending = requests
          .where((item) => !_handledFriendRequests.contains(item.id))
          .firstOrNull;
      if (pending == null) return;
      _handledFriendRequests.add(pending.id);
      _friendRequestPopupOpen = true;
      final l = AppLocalizations.of(context);
      final answer = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: Text(l.friendRequestPopupTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AvatarCircle(user: pending.user, size: 56),
              const SizedBox(height: 12),
              Text(
                l.friendRequestPopupBody(pending.user.name),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, 'later'),
              child: Text(l.friendRequestPopupLater),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, 'decline'),
              child: Text(l.friendRequestPopupDecline),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, 'accept'),
              child: Text(l.friendRequestPopupAccept),
            ),
          ],
        ),
      );
      if (answer == 'accept' || answer == 'decline') {
        try {
          await repository.respondFriendRequest(pending.id, answer == 'accept');
          unawaited(_markFriendRequestNotificationRead(auth, pending.id));
          if (mounted) {
            setState(() {
              _messagesVersion++;
              _profileVersion++;
            });
          }
        } catch (_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(l.friendRequestPopupUnavailable)),
            );
          }
        }
      }
    } catch (_) {
      // A temporarily unreachable API must not interrupt other app screens.
    } finally {
      _checkingFriendRequests = false;
      _friendRequestPopupOpen = false;
    }
  }

  Future<void> _markFriendRequestNotificationRead(
    AuthController auth,
    String requestId,
  ) async {
    try {
      final notifications = NotificationRepository(auth.api);
      final feed = await notifications.load();
      for (final item in feed.items) {
        if (item.isUnread &&
            item.type == 'friend_request' &&
            item.data['request_id']?.toString() == requestId) {
          await notifications.read(item.id);
        }
      }
    } catch (_) {
      // The response succeeded even if clearing its notification did not.
    }
  }

  Future<void> _checkRelationshipRequests() async {
    if (_checkingRelationships ||
        _relationshipPopupOpen ||
        _friendRequestPopupOpen ||
        _invitationOpen ||
        !mounted) {
      return;
    }
    if (WidgetsBinding.instance.lifecycleState != null &&
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    final auth = AuthScope.maybeOf(context);
    if (auth?.token == null) return;
    _checkingRelationships = true;
    try {
      final repository = SocialRepository(auth!.api);
      final pending = await repository.pendingRelationships();
      if (!mounted || _friendRequestPopupOpen || _invitationOpen) return;
      ProfileRelationship? request;
      String? requestKey;
      for (final item in pending) {
        final key =
            '${item.id}:${item.status}:${item.pendingType ?? item.type}';
        if (!_handledRelationshipRequests.contains(key)) {
          request = item;
          requestKey = key;
          break;
        }
      }
      if (request == null || requestKey == null) return;
      final selected = request;
      _handledRelationshipRequests.add(requestKey);
      _relationshipPopupOpen = true;
      final l = AppLocalizations.of(context);
      final type = switch (selected.pendingType ?? selected.type) {
        'dating' => l.relationshipDating,
        'engaged' => l.relationshipEngaged,
        'married' => l.relationshipMarried,
        'brotherhood' => l.relationshipBrotherhood,
        _ => selected.pendingType ?? selected.type,
      };
      final answer = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: Text(l.relationshipPopupTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AvatarCircle(user: selected.partner, size: 56),
              const SizedBox(height: 12),
              Text(
                selected.pendingType == null
                    ? l.relationshipPopupRequestBody(
                        selected.partner.name,
                        type,
                      )
                    : l.relationshipPopupChangeBody(
                        selected.partner.name,
                        type,
                      ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, 'later'),
              child: Text(l.relationshipPopupLater),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, 'decline'),
              child: Text(l.relationshipDecline),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, 'accept'),
              child: Text(l.relationshipAccept),
            ),
          ],
        ),
      );
      if (answer == 'accept' || answer == 'decline') {
        try {
          await repository.respondRelationship(selected.id, answer!);
          unawaited(_markRelationshipNotificationRead(auth, selected.id));
        } catch (_) {
          if (mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(l.relationshipUnavailable)));
          }
        }
      }
    } catch (_) {
      // A temporarily unreachable API must not interrupt other app screens.
    } finally {
      _checkingRelationships = false;
      _relationshipPopupOpen = false;
    }
  }

  Future<void> _markRelationshipNotificationRead(
    AuthController auth,
    int relationshipId,
  ) async {
    try {
      final notifications = NotificationRepository(auth.api);
      final feed = await notifications.load();
      for (final item in feed.items) {
        if (item.isUnread &&
            (item.type == 'relationship_request' ||
                item.type == 'relationship_change') &&
            item.data['relationship_id']?.toString() ==
                relationshipId.toString()) {
          await notifications.read(item.id);
        }
      }
    } catch (_) {
      // The action succeeded even if clearing its notification did not.
    }
  }

  void _startPresence() {
    if (_presenceTimer != null) return;
    unawaited(_sendPresence());
    _presenceTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => unawaited(_sendPresence()),
    );
  }

  Future<void> _sendPresence() async {
    if (_presenceInFlight || !mounted) return;
    final auth = AuthScope.maybeOf(context);
    if (auth?.token == null) return;
    _presenceInFlight = true;
    try {
      await auth!.api.post('/presence/heartbeat');
    } catch (_) {
      // The server expires the previous heartbeat if connectivity is lost.
    } finally {
      _presenceInFlight = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startPresence();
      unawaited(_checkDailyReward());
    } else {
      _presenceTimer?.cancel();
      _presenceTimer = null;
    }
  }

  Future<void> _checkNotifications() async {
    if (_checkingNotifications || !mounted) return;
    final auth = AuthScope.maybeOf(context);
    if (auth?.token == null || auth!.publicId == null) return;
    _checkingNotifications = true;
    try {
      final feed = await NotificationRepository(auth.api).load();
      if (!mounted || feed.items.isEmpty) return;
      final preferences = await SharedPreferences.getInstance();
      final key = 'last_notification_${auth.publicId}';
      final lastSeen = preferences.getInt(key) ?? 0;
      final latestId = feed.items
          .map((item) => item.id)
          .reduce((a, b) => a > b ? a : b);
      final fresh = feed.items
          .where(
            (item) =>
                item.isUnread &&
                item.id > lastSeen &&
                item.type != 'friend_request' &&
                item.type != 'relationship_request' &&
                item.type != 'relationship_change',
          )
          .toList(growable: false);
      if (latestId > lastSeen) await preferences.setInt(key, latestId);
      if (!mounted || fresh.isEmpty) return;
      final item = fresh.reduce((a, b) => a.id > b.id ? a : b);
      final l = AppLocalizations.of(context);
      final name = item.actor?.name ?? l.notificationsSomeone;
      final title = switch (item.type) {
        'direct_message' => l.notificationDirectMessage(name),
        'gift_received' => l.notificationGiftReceived(name),
        'room_mention' => l.notificationRoomMention(
          name,
          item.data['room_name']?.toString() ?? '',
        ),
        'room_message' => l.notificationRoomMessage(
          name,
          item.data['room_name']?.toString() ?? '',
        ),
        'friend_request' => l.notificationFriendRequest(name),
        'friend_accepted' => l.notificationFriendAccepted(name),
        'new_follower' => l.notificationNewFollower(name),
        'room_invitation' => l.notificationRoomInvitation(name),
        'game_invitation' => l.gameInvitation(name),
        'room_favorited' => l.roomActivityFavorite(
          name,
          item.data['room_name']?.toString() ?? '',
        ),
        'room_membership_requested' => l.roomActivityMembershipRequested(
          name,
          item.data['room_name']?.toString() ?? '',
        ),
        'room_membership_invited' => l.roomMembershipInviteBody(
          name,
          item.data['room_name']?.toString() ?? '',
        ),
        'room_membership_accepted' => l.roomActivityMembershipAccepted(
          item.data['member_name']?.toString() ?? name,
          item.data['room_name']?.toString() ?? '',
        ),
        'room_membership_declined' => l.roomMembershipDeclined(
          name,
          item.data['room_name']?.toString() ?? '',
        ),
        _ => l.notificationsTitle,
      };
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(title),
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: l.notificationView,
            onPressed: () async {
              await Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => const NotificationsScreen(),
                ),
              );
              if (mounted) unawaited(_refreshUnread());
            },
          ),
        ),
      );
      unawaited(_refreshUnread());
    } catch (_) {
    } finally {
      _checkingNotifications = false;
    }
  }

  Future<void> _checkInvitations() async {
    if (_invitationOpen ||
        _checkingInvitations ||
        _relationshipPopupOpen ||
        _friendRequestPopupOpen ||
        !mounted) {
      return;
    }
    final auth = AuthScope.maybeOf(context);
    if (auth?.token == null) return;
    _checkingInvitations = true;
    try {
      List<RoomMembershipInvitation> memberships = const [];
      try {
        memberships = await RoomRepository(
          auth!.api,
          currentUserId: auth.publicId,
        ).membershipInvitations();
      } catch (_) {
        // Room-entry invitations still work while the API is being updated.
      }
      if (!mounted || _relationshipPopupOpen || _friendRequestPopupOpen) return;
      final membership = memberships
          .where(
            (item) => !_handledInvitations.contains(
              'membership:${item.id}:${item.revision}',
            ),
          )
          .firstOrNull;
      if (membership != null) {
        _invitationOpen = true;
        _handledInvitations.add(
          'membership:${membership.id}:${membership.revision}',
        );
        await showRoomMembershipInvitation(context, membership);
        return;
      }
      final repository = SocialRepository(auth!.api);
      final invites = await repository.roomInvitations();
      final pending = invites
          .where((item) => !_handledInvitations.contains(item.id))
          .firstOrNull;
      if (pending == null ||
          !mounted ||
          _relationshipPopupOpen ||
          _friendRequestPopupOpen) {
        return;
      }
      _invitationOpen = true;
      _handledInvitations.add(pending.id);
      final l = AppLocalizations.of(context);
      final accept = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l.roomInvitationPopupTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (pending.room.imageUrl != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: BlurredNetworkImage(
                    url: pending.room.imageUrl!,
                    height: 110,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              const SizedBox(height: 12),
              Text(
                l.roomInvitationPopupBody(
                  pending.inviter.name,
                  pending.room.name,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l.roomInvitationDecline),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(l.roomInvitationJoin),
            ),
          ],
        ),
      );
      final room = await repository.respondRoomInvitation(
        pending.id,
        accept == true,
      );
      if (room != null && mounted) {
        await Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => RoomScreen(room: room)));
      }
    } catch (_) {
    } finally {
      _invitationOpen = false;
      _checkingInvitations = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pages.dispose();
    _presenceTimer?.cancel();
    _invitationTimer?.cancel();
    _notificationTimer?.cancel();
    _relationshipTimer?.cancel();
    _friendRequestTimer?.cancel();
    if (_socialRequestRealtime != null) {
      unawaited(_socialRequestRealtime!.dispose());
    }
    super.dispose();
  }

  Future<void> _refreshUnread() async {
    final auth = AuthScope.maybeOf(context);
    if (auth?.token == null) return;
    try {
      final conversations = await DirectMessageRepository(
        auth!.api,
        currentUserId: auth.publicId,
      ).conversations();
      if (mounted) {
        setState(() => _unread = conversations.fold(0, (n, c) => n + c.unread));
      }
    } catch (_) {}
  }

  /// Games is not a nav destination in the mockup — it is pushed on top, so
  /// the back arrow in its app bar has somewhere to go.
  void _openGames() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/games'),
        builder: (_) => const GamesScreen(),
      ),
    );
  }

  Future<void> _openCreate() async {
    final action = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const CreateScreen(),
    );
    if (!mounted || action != 'room') return;
    final room = await Navigator.of(context).push<Room>(
      MaterialPageRoute<Room>(builder: (_) => const CreateRoomScreen()),
    );
    if (!mounted || room == null) return;
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => RoomScreen(room: room)));
    if (mounted) {
      _selectTab(1);
    }
  }

  void _selectTab(int index) {
    if (_index == index) return;
    if (_pages.hasClients && _pages.page?.round() != index) {
      _pages.jumpToPage(index);
    }
    setState(() {
      _index = index;
      if (index == 1) _roomsVersion++;
      if (index == 3) _messagesVersion++;
      if (index == 4) _profileVersion++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // The nav bar is opaque, so letting content slide under it just hides
      // rows. Keep the body above it.
      body: PageView(
        controller: _pages,
        onPageChanged: _selectTab,
        children: [
          HomeScreen(
            onSeeAllGames: _openGames,
            onVoiceRooms: () => _selectTab(1),
            onProfile: () => _selectTab(4),
            active: _index == 0,
          ),
          RoomsScreen(key: ValueKey(_roomsVersion), onCreate: _openCreate),
          const MomentsScreen(),
          MessagesScreen(
            key: ValueKey(_messagesVersion),
            active: _index == 3,
            onUnreadChanged: (value) {
              if (mounted && value != _unread) setState(() => _unread = value);
            },
          ),
          ProfileScreen(key: ValueKey(_profileVersion)),
        ].map((child) => _KeptTab(child: child)).toList(),
      ),
      bottomNavigationBar: _BottomNav(
        current: _index,
        unread: _unread,
        onTap: _selectTab,
      ),
    );
  }
}

class _KeptTab extends StatefulWidget {
  const _KeptTab({required this.child});
  final Widget child;
  @override
  State<_KeptTab> createState() => _KeptTabState();
}

class _KeptTabState extends State<_KeptTab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({
    required this.current,
    required this.onTap,
    required this.unread,
  });

  final int current;
  final ValueChanged<int> onTap;
  final int unread;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final l10n = AppLocalizations.of(context);

    return Container(
      decoration: BoxDecoration(
        color: AppPalette.of(context).bgElevated,
        border: Border(top: BorderSide(color: AppPalette.of(context).divider)),
      ),
      padding: EdgeInsets.only(bottom: bottomInset, top: 4),
      child: SizedBox(
        height: 58,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Row(
              children: [
                _NavItem(
                  icon: Icons.sports_esports_outlined,
                  selectedIcon: Icons.sports_esports_rounded,
                  tint: AppColors.primary,
                  label: l10n.navHome,
                  selected: current == 0,
                  onTap: () => onTap(0),
                ),
                _NavItem(
                  icon: Icons.graphic_eq_rounded,
                  selectedIcon: Icons.graphic_eq_rounded,
                  tint: AppColors.liveCardTo,
                  label: l10n.navRooms,
                  selected: current == 1,
                  onTap: () => onTap(1),
                ),
                _NavItem(
                  icon: Icons.photo_library_outlined,
                  selectedIcon: Icons.photo_library_rounded,
                  tint: AppColors.createCardTo,
                  label: l10n.momentsTitle,
                  selected: current == 2,
                  onTap: () => onTap(2),
                ),
                _NavItem(
                  icon: Icons.chat_bubble_outline_rounded,
                  selectedIcon: Icons.chat_bubble_rounded,
                  tint: AppColors.micActive,
                  label: l10n.navMessages,
                  selected: current == 3,
                  badge: unread,
                  onTap: () => onTap(3),
                ),
                _NavItem(
                  icon: Icons.person_outline_rounded,
                  selectedIcon: Icons.person_rounded,
                  tint: AppColors.primary,
                  label: l10n.navProfile,
                  selected: current == 4,
                  onTap: () => onTap(4),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.tint,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final IconData selectedIcon;
  final Color tint;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final color = selected ? palette.textPrimary : palette.textSecondary;

    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  if (selected)
                    ArcadeAccent(
                      tint: tint,
                      child: Container(
                        width: 46,
                        height: 29,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          gradient: LinearGradient(
                            begin: AlignmentDirectional.topStart,
                            end: AlignmentDirectional.bottomEnd,
                            colors: [
                              tint,
                              Color.lerp(tint, AppColors.heroFrom, .5)!,
                            ],
                          ),
                        ),
                        child: Icon(
                          selectedIcon,
                          size: 22,
                          color: Colors.white,
                        ),
                      ),
                    )
                  else
                    SizedBox(
                      width: 46,
                      height: 29,
                      child: Center(child: Icon(icon, size: 22, color: color)),
                    ),
                  if (badge > 0)
                    PositionedDirectional(
                      top: -4,
                      end: -8,
                      child: UnreadBadge(count: badge),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: kFontFamily,
                  fontFamilyFallback: kFontFallback,
                  fontSize: 10,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
