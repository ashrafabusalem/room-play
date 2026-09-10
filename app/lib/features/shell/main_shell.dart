import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/direct_message_repository.dart';
import '../../data/models.dart';
import '../../data/notification_repository.dart';
import '../../data/social_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/common.dart';
import '../create/create_screen.dart';
import '../create/create_room_screen.dart';
import '../games/games_screen.dart';
import '../home/home_screen.dart';
import '../messages/messages_screen.dart';
import '../notifications/notifications_screen.dart';
import '../profile/profile_screen.dart';
import '../rooms/rooms_screen.dart';
import '../rooms/room_screen.dart';
import '../auth/auth_controller.dart';

/// Bottom-nav container: Home · Rooms · (+) · Messages · Profile.
///
/// The centre (+) is not a tab — it opens the Create sheet, matching the
/// mockup where "Create" is a modal, not a destination.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  int _roomsVersion = 0;
  int _messagesVersion = 0;
  int _profileVersion = 0;
  int _unread = 0;
  Timer? _invitationTimer;
  Timer? _notificationTimer;
  bool _invitationOpen = false;
  bool _checkingNotifications = false;
  final Set<String> _handledInvitations = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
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
          .where((item) => item.isUnread && item.id > lastSeen)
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
    if (_invitationOpen || !mounted) return;
    final auth = AuthScope.maybeOf(context);
    if (auth?.token == null) return;
    try {
      final repository = SocialRepository(auth!.api);
      final invites = await repository.roomInvitations();
      final pending = invites
          .where((item) => !_handledInvitations.contains(item.id))
          .firstOrNull;
      if (pending == null || !mounted) return;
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
                  child: Image.network(
                    pending.room.imageUrl!,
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
    }
  }

  @override
  void dispose() {
    _invitationTimer?.cancel();
    _notificationTimer?.cancel();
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
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const GamesScreen()));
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
      setState(() {
        _index = 1;
        _roomsVersion++;
      });
    }
  }

  void _selectTab(int index) {
    setState(() {
      _index = index;
      if (index == 1) _roomsVersion++;
      if (index == 2) _messagesVersion++;
      if (index == 3) _profileVersion++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // The nav bar is opaque, so letting content slide under it just hides
      // rows. Keep the body above it.
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(
            onSeeAllGames: _openGames,
            onVoiceRooms: () => _selectTab(1),
          ),
          RoomsScreen(key: ValueKey(_roomsVersion)),
          MessagesScreen(
            key: ValueKey(_messagesVersion),
            onUnreadChanged: (value) {
              if (mounted && value != _unread) setState(() => _unread = value);
            },
          ),
          ProfileScreen(key: ValueKey(_profileVersion)),
        ],
      ),
      bottomNavigationBar: _BottomNav(
        current: _index,
        unread: _unread,
        onTap: _selectTab,
        onCreate: _openCreate,
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({
    required this.current,
    required this.onTap,
    required this.onCreate,
    required this.unread,
  });

  final int current;
  final ValueChanged<int> onTap;
  final VoidCallback onCreate;
  final int unread;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final l10n = AppLocalizations.of(context);

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.bgElevated,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      padding: EdgeInsets.only(bottom: bottomInset, top: 8),
      child: SizedBox(
        height: 58,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Row(
              children: [
                _NavItem(
                  icon: Icons.home_rounded,
                  label: l10n.navHome,
                  selected: current == 0,
                  onTap: () => onTap(0),
                ),
                _NavItem(
                  icon: Icons.hexagon_outlined,
                  label: l10n.navRooms,
                  selected: current == 1,
                  onTap: () => onTap(1),
                ),
                const Spacer(flex: 1),
                _NavItem(
                  icon: Icons.chat_bubble_rounded,
                  label: l10n.navMessages,
                  selected: current == 2,
                  badge: unread,
                  onTap: () => onTap(2),
                ),
                _NavItem(
                  icon: Icons.person_rounded,
                  label: l10n.navProfile,
                  selected: current == 3,
                  onTap: () => onTap(3),
                ),
              ],
            ),
            Positioned(
              top: -22,
              child: GestureDetector(
                onTap: onCreate,
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.accent, Color(0xFF2E7DF7)],
                    ),
                    border: Border.all(color: AppColors.bgElevated, width: 4),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.accent.withValues(alpha: 0.35),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ),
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
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.accent : AppColors.textTertiary;

    return Expanded(
      flex: 2,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(icon, size: 22, color: color),
                if (badge > 0)
                  Positioned(
                    top: -6,
                    right: -12,
                    child: UnreadBadge(count: badge),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontFamily: kFontFamily,
                fontFamilyFallback: kFontFallback,
                fontSize: 10,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
