import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../data/models.dart';
import '../../data/social_repository.dart';
import '../../data/room_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common.dart';
import '../../widgets/raised_action_button.dart';
import '../auth/auth_controller.dart';
import '../rooms/room_screen.dart';
import 'add_friend_screen.dart';
import 'public_profile_screen.dart';
import 'remove_friend_dialog.dart';

class SocialHubScreen extends StatefulWidget {
  const SocialHubScreen({
    super.key,
    this.initialTab = 0,
    this.userId,
    this.userName,
    this.onOpenProfile,
    this.onPanelBack,
    this.onPanelClose,
    this.active = true,
  });
  final int initialTab;
  final String? userId;
  final String? userName;
  final ValueChanged<String>? onOpenProfile;
  final VoidCallback? onPanelBack;
  final VoidCallback? onPanelClose;
  final bool active;
  @override
  State<SocialHubScreen> createState() => _SocialHubScreenState();
}

class _SocialHubScreenState extends State<SocialHubScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final TabController _tabs = TabController(
    length: widget.userId == null ? 5 : 3,
    initialIndex: widget.initialTab,
    vsync: this,
  );
  List<AppUser> _friends = [];
  List<AppUser> _followers = [];
  List<AppUser> _following = [];
  List<FriendRequestItem> _requests = [];
  List<RoomInvitationItem> _invites = [];
  String _presenceFilter = 'all';
  bool _loading = true;
  bool _started = false;
  bool _refreshing = false;
  Timer? _timer;

  SocialRepository get _repo => SocialRepository(AuthScope.of(context).api);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    unawaited(_load());
    _startRefreshing();
  }

  void _startRefreshing() {
    if (!widget.active) return;
    _timer ??= Timer.periodic(
      const Duration(seconds: 5),
      (_) => unawaited(_load()),
    );
  }

  @override
  void didUpdateWidget(covariant SocialHubScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active == widget.active) return;
    if (widget.active) {
      _startRefreshing();
      unawaited(_load());
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startRefreshing();
      unawaited(_load());
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  Future<void> _load() async {
    if (_refreshing) return;
    _refreshing = true;
    if (widget.userId != null) {
      try {
        final values = await Future.wait([
          _repo.profileSocial(widget.userId!, 'friends'),
          _repo.profileSocial(widget.userId!, 'followers'),
          _repo.profileSocial(widget.userId!, 'following'),
        ]);
        if (mounted) {
          setState(() {
            _friends = values[0];
            _followers = values[1];
            _following = values[2];
          });
        }
      } catch (_) {
        if (mounted && _loading) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(AppLocalizations.of(context).errorNetwork)),
          );
        }
      } finally {
        _refreshing = false;
        if (mounted) setState(() => _loading = false);
      }
      return;
    }
    try {
      final friends = await _repo.friends();
      friends.sort(
        (a, b) => (b.isOnline ? 1 : 0).compareTo(a.isOnline ? 1 : 0),
      );
      if (mounted) setState(() => _friends = friends);
    } catch (_) {
      if (mounted && _loading) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).errorNetwork)),
        );
      }
    }
    try {
      final values = await Future.wait([
        _repo.friendRequests(),
        _repo.roomInvitations(),
        _repo.followers(),
        _repo.following(),
      ]);
      if (mounted) {
        setState(() {
          _requests = values[0] as List<FriendRequestItem>;
          _invites = values[1] as List<RoomInvitationItem>;
          _followers = values[2] as List<AppUser>;
          _following = values[3] as List<AppUser>;
        });
      }
    } catch (_) {
      if (mounted && _loading) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).errorNetwork)),
        );
      }
    } finally {
      _refreshing = false;
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _acting = false;

  /// Runs one list action, telling the user when it did not go through.
  Future<void> _act(Future<void> Function() action) async {
    if (_acting) return;
    _acting = true;
    try {
      await action();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).profileActionFailed),
          ),
        );
      }
    } finally {
      _acting = false;
      if (mounted) await _load();
    }
  }

  Future<void> _respondFriend(FriendRequestItem request, bool accept) =>
      _act(() => _repo.respondFriendRequest(request.id, accept));

  Future<void> _removeFriend(AppUser user) async {
    if (!await confirmRemoveFriend(context, user.name) || !mounted) return;
    await _act(() => _repo.removeFriend(user.id));
  }

  Future<void> _removeFollower(AppUser user) =>
      _act(() => _repo.removeFollower(user.id));

  Future<void> _unfollow(AppUser user) =>
      _act(() => _repo.follow(user.id, false));

  Future<void> _respondInvite(RoomInvitationItem invite, bool accept) async {
    Room? room;
    await _act(() async {
      room = await _repo.respondRoomInvitation(invite.id, accept);
    });
    final joined = room;
    if (joined != null && mounted) {
      await Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => RoomScreen(room: joined)));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: widget.onPanelBack == null
            ? null
            : BackButton(
                key: const ValueKey('room-profile-back'),
                onPressed: widget.onPanelBack,
              ),
        centerTitle: true,
        toolbarHeight: 56,
        title: Text(widget.userName ?? l10n.socialFriends),
        actions: widget.onPanelClose != null
            ? [
                CloseButton(
                  key: const ValueKey('room-profile-close'),
                  onPressed: widget.onPanelClose,
                ),
              ]
            : widget.userId == null
            ? [
                IconButton(
                  tooltip: l10n.socialAddFriend,
                  onPressed: () async {
                    await Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => const AddFriendScreen(),
                      ),
                    );
                    if (mounted) await _load();
                  },
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                ),
                const SizedBox(width: 8),
              ]
            : null,
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          padding: const EdgeInsetsDirectional.fromSTEB(8, 0, 8, 0),
          labelPadding: const EdgeInsets.symmetric(horizontal: 16),
          labelColor: AppPalette.of(context).textPrimary,
          unselectedLabelColor: AppPalette.of(context).textSecondary,
          labelStyle: Theme.of(context).textTheme.labelLarge
              ?.copyWith(fontWeight: FontWeight.w700),
          dividerColor: AppPalette.of(context).line,
          indicatorColor: AppColors.primary,
          indicatorWeight: 3,
          indicatorSize: TabBarIndicatorSize.label,
          tabs: [
            Tab(text: l10n.socialFriends),
            Tab(text: l10n.profileFollowers),
            Tab(text: l10n.profileFollowing),
            if (widget.userId == null) ...[
              Tab(text: '${l10n.socialRequests} (${_requests.length})'),
              Tab(text: '${l10n.socialInvitations} (${_invites.length})'),
            ],
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabs,
              children: [
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        16,
                        12,
                        16,
                        0,
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<String>(
                          showSelectedIcon: false,
                          style: ButtonStyle(
                            padding: const WidgetStatePropertyAll(
                              EdgeInsets.symmetric(horizontal: 6),
                            ),
                            textStyle: WidgetStatePropertyAll(
                              Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(fontSize: 11),
                            ),
                          ),
                          segments: [
                            ButtonSegment(
                              value: 'all',
                              label: Text(
                                l10n.friendsFilterAll,
                                key: const Key('friends-filter-all'),
                              ),
                            ),
                            ButtonSegment(
                              value: 'online',
                              icon: const Icon(
                                Icons.circle,
                                size: 9,
                                color: AppColors.success,
                              ),
                              label: Text(
                                l10n.friendOnline,
                                key: const Key('friends-filter-online'),
                              ),
                            ),
                            ButtonSegment(
                              value: 'offline',
                              icon: const Icon(
                                Icons.circle,
                                size: 9,
                                color: AppColors.danger,
                              ),
                              label: Text(
                                l10n.friendOffline,
                                key: const Key('friends-filter-offline'),
                              ),
                            ),
                          ],
                          selected: {_presenceFilter},
                          onSelectionChanged: (value) =>
                              setState(() => _presenceFilter = value.first),
                        ),
                      ),
                    ),
                    Expanded(
                      child: _UserList(
                        users:
                            (_friends
                                .where(
                                  (user) =>
                                      _presenceFilter == 'all' ||
                                      user.isOnline ==
                                          (_presenceFilter == 'online'),
                                )
                                .toList()
                              ..sort((a, b) {
                                final online = (b.isOnline ? 1 : 0).compareTo(
                                  a.isOnline ? 1 : 0,
                                );
                                return online != 0
                                    ? online
                                    : a.name.toLowerCase().compareTo(
                                        b.name.toLowerCase(),
                                      );
                              })),
                        onOpenProfile: widget.onOpenProfile,
                        showPresence: true,
                        empty: _presenceFilter == 'all'
                            ? l10n.socialEmptyFriends
                            : l10n.friendsFilterEmpty,
                        onRemove: widget.userId == null ? _removeFriend : null,
                        removeLabel: l10n.socialRemoveFriend,
                      ),
                    ),
                  ],
                ),
                _UserList(
                  users: _followers,
                  onOpenProfile: widget.onOpenProfile,
                  empty: l10n.socialEmptyFriends,
                  onRemove: widget.userId == null ? _removeFollower : null,
                  removeLabel: l10n.socialRemoveFollower,
                ),
                _UserList(
                  users: _following,
                  onOpenProfile: widget.onOpenProfile,
                  empty: l10n.socialEmptyFriends,
                  onRemove: widget.userId == null ? _unfollow : null,
                  removeLabel: l10n.socialUnfollow,
                ),
                if (widget.userId == null)
                  _ActionList(
                    empty: l10n.socialEmptyRequests,
                    count: _requests.length,
                    itemBuilder: (context, index) {
                      final item = _requests[index];
                      return _SocialTile(
                        user: item.user,
                        actions: [
                          RaisedActionButton(
                            quiet: true,
                            compact: true,
                            onPressed: () => _respondFriend(item, false),
                            child: Text(l10n.socialDecline),
                          ),
                          RaisedActionButton(
                            compact: true,
                            onPressed: () => _respondFriend(item, true),
                            child: Text(l10n.socialAccept),
                          ),
                        ],
                      );
                    },
                  ),
                if (widget.userId == null)
                  _ActionList(
                    empty: l10n.socialEmptyInvites,
                    count: _invites.length,
                    itemBuilder: (context, index) {
                      final item = _invites[index];
                      return _SocialTile(
                        user: item.inviter,
                        title: item.room.name,
                        subtitle: item.inviter.name,
                        actions: [
                          RaisedActionButton(
                            quiet: true,
                            compact: true,
                            onPressed: () => _respondInvite(item, false),
                            child: Text(l10n.socialDecline),
                          ),
                          RaisedActionButton(
                            compact: true,
                            onPressed: () => _respondInvite(item, true),
                            child: Text(l10n.socialJoinRoom),
                          ),
                        ],
                      );
                    },
                  ),
              ],
            ),
    );
  }
}

class _UserList extends StatelessWidget {
  const _UserList({
    required this.users,
    required this.empty,
    this.onRemove,
    this.removeLabel,
    this.onOpenProfile,
    this.showPresence = false,
  });
  final List<AppUser> users;
  final String empty;
  final ValueChanged<AppUser>? onRemove;
  final String? removeLabel;
  final ValueChanged<String>? onOpenProfile;
  final bool showPresence;
  @override
  Widget build(BuildContext context) => users.isEmpty
      ? _Empty(text: empty)
      : ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: users.length,
          itemBuilder: (_, index) => _SocialTile(
            user: users[index],
            showPresence: showPresence,
            onOpenProfile: onOpenProfile,
            actions: onRemove == null
                ? const []
                : [
                    IconButton(
                      tooltip:
                          removeLabel ??
                          AppLocalizations.of(context).socialRemoveFriend,
                      onPressed: () => onRemove!(users[index]),
                      icon: const Icon(Icons.person_remove_rounded),
                    ),
                  ],
          ),
        );
}

class _ActionList extends StatelessWidget {
  const _ActionList({
    required this.empty,
    required this.count,
    required this.itemBuilder,
  });
  final String empty;
  final int count;
  final IndexedWidgetBuilder itemBuilder;
  @override
  Widget build(BuildContext context) => count == 0
      ? _Empty(text: empty)
      : ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: count,
          itemBuilder: itemBuilder,
        );
}

class _SocialTile extends StatelessWidget {
  const _SocialTile({
    required this.user,
    this.actions = const [],
    this.title,
    this.subtitle,
    this.onOpenProfile,
    this.showPresence = false,
  });
  final AppUser user;
  final List<Widget> actions;
  final String? title, subtitle;
  final ValueChanged<String>? onOpenProfile;
  final bool showPresence;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    decoration: BoxDecoration(
      color: AppPalette.of(context).bgElevated,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(
        color: AppPalette.of(context).textPrimary.withValues(alpha: .08),
      ),
    ),
    clipBehavior: Clip.antiAlias,
    child: Material(
      color: Colors.transparent,
      child: Column(
        children: [
          ListTile(
            contentPadding: const EdgeInsetsDirectional.fromSTEB(
              16,
              10,
              12,
              10,
            ),
            onTap: () => onOpenProfile != null
                ? onOpenProfile!(user.id)
                : Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PublicProfileScreen(userId: user.id),
                    ),
                  ),
            leading: AvatarCircle(
              user: user,
              size: 46,
              showPresence: showPresence,
            ),
            title: Text(
              title ?? user.name,
              textDirection: directionOf(title ?? user.name),
              style: TextStyle(
                color: AppPalette.of(context).textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  subtitle ??
                      '${user.isOnline ? AppLocalizations.of(context).friendOnline : AppLocalizations.of(context).friendOffline}${user.roomName == null ? "" : " · ${user.roomName}"}',
                  style: TextStyle(
                    color: AppPalette.of(context).textSecondary,
                    fontSize: 12,
                    height: 1.6,
                  ),
                ),
                if (user.roomId != null && user.isOnline)
                  Padding(
                    padding: const EdgeInsets.only(top: 10, bottom: 4),
                    child: RaisedActionButton(
                      compact: true,
                      icon: Icons.meeting_room_outlined,
                      onPressed: () async {
                        try {
                          final auth = AuthScope.of(context);
                          final room = await RoomRepository(
                            auth.api,
                            currentUserId: auth.publicId,
                          ).show(user.roomId!);
                          if (context.mounted) {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => RoomScreen(room: room),
                              ),
                            );
                          }
                        } catch (_) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  AppLocalizations.of(context).errorUnexpected,
                                ),
                              ),
                            );
                          }
                        }
                      },
                      child: Text(AppLocalizations.of(context).joinFriend),
                    ),
                  ),
              ],
            ),
            trailing: actions.length == 1 && actions.first is IconButton
                ? actions.first
                : Icon(
                    Directionality.of(context) == TextDirection.rtl
                        ? Icons.chevron_left_rounded
                        : Icons.chevron_right_rounded,
                    color: AppPalette.of(context).textSecondary,
                  ),
          ),
          if (actions.isNotEmpty &&
              !(actions.length == 1 && actions.first is IconButton))
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 14),
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Wrap(spacing: 10, runSpacing: 10, children: actions),
              ),
            ),
        ],
      ),
    ),
  );
}

class _Empty extends StatelessWidget {
  const _Empty({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppPalette.of(context).bgElevated,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Icon(
              Icons.people_outline_rounded,
              size: 42,
              color: AppPalette.of(context).textPrimary,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(color: AppPalette.of(context).textPrimary),
          ),
        ],
      ),
    ),
  );
}
