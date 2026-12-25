import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models.dart';
import '../../data/notification_repository.dart';
import '../../data/room_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/common.dart';
import '../auth/auth_controller.dart';
import '../messages/conversation_screen.dart';
import '../profile/public_profile_screen.dart';
import '../profile/social_hub_screen.dart';
import '../rooms/room_screen.dart';
import '../rooms/room_membership_invitation_dialog.dart';
import '../games/room_pool_screen.dart';
import '../games/ludo_screen.dart';
import '../games/color_clash_screen.dart';
import '../games/spy_game_screen.dart';
import '../games/truth_or_dare_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  NotificationRepository? _repository;
  NotificationFeed? _feed;
  bool _changed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_repository != null) return;
    _repository = NotificationRepository(AuthScope.of(context).api);
    _load();
  }

  Future<void> _load() async {
    try {
      final feed = await _repository!.load();
      if (mounted) setState(() => _feed = feed);
    } catch (_) {
      if (mounted) {
        setState(
          () => _feed = const NotificationFeed(unreadCount: 0, items: []),
        );
      }
    }
  }

  Future<void> _readAll() async {
    await _repository!.readAll();
    _changed = true;
    await _load();
  }

  Future<void> _open(InboxNotification item) async {
    if (item.isUnread) {
      await _repository!.read(item.id);
      _changed = true;
      await _load();
    }
    if (!mounted) return;
    final actor = item.actor;
    Widget? destination;
    switch (item.type) {
      case 'room_membership_invited':
        try {
          final auth = AuthScope.of(context);
          final invitations = await RoomRepository(
            auth.api,
            currentUserId: auth.publicId,
          ).membershipInvitations();
          final invitation = invitations
              .where(
                (value) => value.roomId == item.data['room_id']?.toString(),
              )
              .firstOrNull;
          if (mounted && invitation != null) {
            await showRoomMembershipInvitation(context, invitation);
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
        return;
      case 'game_invitation':
        try {
          final expiry = DateTime.tryParse(
            item.data['expires_at']?.toString() ?? '',
          );
          if (expiry == null || DateTime.now().isAfter(expiry)) {
            throw StateError('Expired');
          }
          final game = item.data['game']?.toString();
          if (!{
            'pool',
            'ludo',
            'cards',
            'spy',
            'truth_or_dare',
          }.contains(game)) {
            throw StateError('Unknown game');
          }
          final auth = AuthScope.of(context);
          final room = await RoomRepository(
            auth.api,
            currentUserId: auth.publicId,
          ).join(item.data['room_id'].toString());
          destination = switch (game) {
            'pool' => RoomPoolScreen(room: room),
            'ludo' => LudoScreen(room: room),
            'cards' => ColorClashScreen(room: room),
            'spy' => SpyGameScreen(room: room),
            _ => TruthOrDareScreen(room: room),
          };
        } catch (_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  AppLocalizations.of(context).gameInvitationExpired,
                ),
              ),
            );
          }
        }
      case 'new_follower':
      case 'friend_accepted':
      case 'relationship_request':
      case 'relationship_change':
      case 'relationship_accept':
      case 'relationship_decline':
      case 'relationship_end':
        if (actor != null) destination = PublicProfileScreen(userId: actor.id);
      case 'friend_request':
      case 'room_invitation':
        destination = const SocialHubScreen();
      case 'direct_message':
        final conversationId = item.data['conversation_id']?.toString();
        if (actor != null && conversationId != null) {
          destination = ConversationScreen(
            conversation: Conversation(
              id: conversationId,
              userId: actor.id,
              name: actor.name,
              avatarUrl: actor.avatarUrl,
              preview: item.data['preview']?.toString() ?? '',
              time: '',
            ),
          );
        }
      case 'group_message':
      case 'group_added':
        final id = item.data['conversation_id']?.toString();
        if (id != null) {
          destination = ConversationScreen(
            conversation: Conversation(
              id: id,
              isGroup: true,
              name: item.data['group_name']?.toString() ?? '',
              preview: item.data['preview']?.toString() ?? '',
              time: '',
            ),
          );
        }
      case 'gift_received':
      case 'room_mention':
      case 'room_message':
      case 'room_favorited':
      case 'room_membership_requested':
      case 'room_membership_accepted':
      case 'room_membership_declined':
        final roomId = item.data['room_id']?.toString();
        if (roomId != null) {
          try {
            final auth = AuthScope.of(context);
            final room = await RoomRepository(
              auth.api,
              currentUserId: auth.publicId,
            ).show(roomId);
            destination = RoomScreen(room: room);
          } catch (_) {}
        }
    }
    if (!mounted) return;
    if (destination != null) {
      await Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => destination!));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final feed = _feed;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (_, _) => Navigator.of(context).pop(_changed),
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.notificationsTitle),
          actions: [
            if ((feed?.unreadCount ?? 0) > 0)
              TextButton(
                onPressed: _readAll,
                child: Text(l10n.notificationsMarkAllRead),
              ),
          ],
        ),
        body: feed == null
            ? const Center(child: CircularProgressIndicator())
            : feed.items.isEmpty
            ? Center(child: Text(l10n.notificationsEmpty))
            : ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: feed.items.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, index) {
                  final item = feed.items[index];
                  final title = _title(l10n, item);
                  final body = _body(l10n, item);
                  return Material(
                    color: item.isUnread
                        ? AppColors.primary.withValues(alpha: 0.08)
                        : Colors.transparent,
                    child: ListTile(
                      onTap: () => _open(item),
                      leading: _NotificationAvatar(item: item),
                      title: Text(title, textDirection: directionOf(title)),
                      subtitle: body == null
                          ? null
                          : Text(
                              body,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textDirection: directionOf(body),
                            ),
                      trailing: item.isUnread
                          ? const Icon(
                              Icons.circle,
                              size: 9,
                              color: AppColors.primary,
                            )
                          : null,
                    ),
                  );
                },
              ),
      ),
    );
  }

  String _title(AppLocalizations l10n, InboxNotification item) {
    final name = item.actor?.name ?? l10n.notificationsSomeone;
    return switch (item.type) {
      'new_follower' => l10n.notificationNewFollower(name),
      'friend_request' => l10n.notificationFriendRequest(name),
      'friend_accepted' => l10n.notificationFriendAccepted(name),
      'relationship_request' => l10n.notificationRelationshipRequest(name),
      'relationship_change' => l10n.notificationRelationshipChange(name),
      'relationship_accept' => l10n.notificationRelationshipAccepted(name),
      'relationship_decline' => l10n.notificationRelationshipDeclined(name),
      'relationship_end' => l10n.notificationRelationshipEnded(name),
      'room_invitation' => l10n.notificationRoomInvitation(name),
      'game_invitation' => l10n.gameInvitation(name),
      'direct_message' => l10n.notificationDirectMessage(name),
      'gift_received' => l10n.notificationGiftReceived(name),
      'room_mention' => l10n.notificationRoomMention(
        name,
        item.data['room_name']?.toString() ?? '',
      ),
      'room_message' => l10n.notificationRoomMessage(
        name,
        item.data['room_name']?.toString() ?? '',
      ),
      'room_favorited' => l10n.notificationRoomFavorited(name),
      'room_membership_invited' => l10n.roomMembershipInviteBody(
        name,
        item.data['room_name']?.toString() ?? '',
      ),
      'room_membership_requested' => l10n.roomActivityMembershipRequested(
        name,
        item.data['room_name']?.toString() ?? '',
      ),
      'room_membership_accepted' => l10n.roomActivityMembershipAccepted(
        item.data['member_name']?.toString() ?? name,
        item.data['room_name']?.toString() ?? '',
      ),
      'room_membership_declined' => l10n.roomMembershipDeclined(
        name,
        item.data['room_name']?.toString() ?? '',
      ),
      'group_added' => '$name ${l10n.groupAddedNotification}',
      'group_message' => '$name ${l10n.groupMessageNotification}',
      _ => l10n.notificationsTitle,
    };
  }

  String? _body(
    AppLocalizations l10n,
    InboxNotification item,
  ) => switch (item.type) {
    'room_invitation' ||
    'game_invitation' => item.data['room_name']?.toString(),
    'direct_message' || 'group_message' => item.data['preview']?.toString(),
    'group_added' => item.data['group_name']?.toString(),
    'gift_received' =>
      '${item.data['emoji'] ?? '🎁'} ${Localizations.localeOf(context).languageCode == 'ar' ? item.data['gift_name_ar'] : item.data['gift_name_en']}',
    'room_mention' || 'room_message' => item.data['preview']?.toString(),
    _ => null,
  };
}

class _NotificationAvatar extends StatelessWidget {
  const _NotificationAvatar({required this.item});
  final InboxNotification item;

  @override
  Widget build(BuildContext context) {
    final actor = item.actor;
    if (actor != null) {
      return CircleAvatar(
        backgroundColor: AppColors.primary,
        backgroundImage: actor.avatarUrl == null
            ? null
            : NetworkImage(actor.avatarUrl!),
        child: actor.avatarUrl == null ? Text(actor.initials) : null,
      );
    }
    return const CircleAvatar(child: Icon(Icons.notifications_rounded));
  }
}
