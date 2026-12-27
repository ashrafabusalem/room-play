import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/api/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../data/social_repository.dart';
import '../../data/moment_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/common.dart';
import '../../widgets/image_crop_screen.dart';
import '../../widgets/avatar.dart';
import '../../widgets/blurred_network_image.dart';
import '../../widgets/raised_action_button.dart';
import '../auth/auth_controller.dart';
import '../../data/direct_message_repository.dart';
import '../../data/room_repository.dart';
import '../messages/conversation_screen.dart';
import '../games/room_pool_screen.dart';
import '../games/ludo_screen.dart';
import '../games/color_clash_screen.dart';
import '../games/game_artwork.dart';
import '../rooms/room_screen.dart';
import '../moments/moments_screen.dart';
import '../../data/models.dart';
import 'profile_identity_header.dart';
import 'profile_banner.dart';
import 'profile_edit_dialog.dart';
import 'remove_friend_dialog.dart';
import 'social_hub_screen.dart';

class PublicProfileScreen extends StatefulWidget {
  const PublicProfileScreen({
    super.key,
    required this.userId,
    this.inRoom = false,
    this.compact = false,
    this.initialMoments = false,
    this.onGift,
    this.onOpenFullProfile,
    this.onOpenProfile,
    this.onOpenSocial,
    this.onPanelBack,
    this.onPanelClose,
    this.panelCanGoBack = false,
  });
  final String userId;
  final bool inRoom;
  final bool compact;
  final bool initialMoments;
  final VoidCallback? onGift;
  final VoidCallback? onOpenFullProfile;
  final ValueChanged<String>? onOpenProfile;
  final void Function(int tab, String userId, String? name)? onOpenSocial;
  final VoidCallback? onPanelBack;
  final VoidCallback? onPanelClose;
  final bool panelCanGoBack;

  @override
  State<PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen> {
  SocialProfile? _profile;
  int _friendsCount = 0;
  bool _busy = false;
  bool _uploadingImage = false;
  late bool _showMoments = widget.initialMoments;
  bool _loadFailed = false;
  bool _momentsLoading = false;
  bool _momentsFailed = false;
  bool _scrolled = false;
  int? _momentsNext;
  List<MomentPost> _moments = const [];

  SocialRepository get _repo => SocialRepository(AuthScope.of(context).api);

  void _openProfile(String userId) {
    if (widget.onOpenProfile != null) {
      widget.onOpenProfile!(userId);
      return;
    }
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => PublicProfileScreen(userId: userId),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_profile == null && !_busy && !_loadFailed) _load();
  }

  Future<void> _load() async {
    setState(() {
      _busy = true;
      _loadFailed = false;
    });
    final firstLoad = _profile == null;
    try {
      final profile = await _repo.profile(
        widget.userId,
        preview: widget.inRoom || widget.compact,
      );
      if (mounted) {
        setState(() {
          _profile = profile;
          _friendsCount = profile.friends;
        });
        if (firstLoad && _showMoments) _loadMoments();
      }
      if (profile.isMe) {
        try {
          final friends = await _repo.friends();
          if (mounted) setState(() => _friendsCount = friends.length);
        } catch (_) {
          // Keep the last known count if the friends list is unavailable.
        }
      }
    } catch (_) {
      if (mounted && _profile == null) setState(() => _loadFailed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _editOwnProfile(SocialProfile profile) async {
    final saved = await showProfileEditDialog(context, profile);
    if (saved == true && mounted) await _load();
  }

  Widget _profileLoadState(AppLocalizations l) {
    if (!_loadFailed) return const Center(child: CircularProgressIndicator());
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l.errorNetwork, textAlign: TextAlign.center),
            TextButton(onPressed: _load, child: Text(l.engagementRetry)),
          ],
        ),
      ),
    );
  }

  Future<void> _openSocialTab(int tab) async {
    if (widget.onOpenSocial != null) {
      widget.onOpenSocial!(tab, widget.userId, _profile?.name);
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SocialHubScreen(
          initialTab: tab,
          userId: _profile?.isMe == true ? null : widget.userId,
          userName: _profile?.isMe == true ? null : _profile?.name,
        ),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _copyId(String id) async {
    await Clipboard.setData(ClipboardData(text: id));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).profileIdCopied)),
      );
    }
  }

  Future<void> _pickProfileImage({required bool banner}) async {
    if (_uploadingImage) return;
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: banner ? 2400 : 1600,
        maxHeight: banner ? 1600 : 1600,
      );
      if (image == null || !mounted) return;
      final source = await image.readAsBytes();
      if (!mounted) return;
      final bytes = await cropImage(
        context,
        source,
        aspectRatio: banner ? 16 / 9 : 1,
      );
      if (bytes == null) return;
      if (!mounted) return;
      if (bytes.length > 24 * 1024 * 1024) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              banner ? l.profileBannerFailed : l.profilePhotoFailed,
            ),
          ),
        );
        return;
      }
      if (!mounted) return;
      setState(() => _uploadingImage = true);
      final auth = AuthScope.of(context);
      final user = banner
          ? await _repo.updateBanner(bytes, 'banner.png')
          : await _repo.updateAvatar(bytes, 'avatar.png');
      await auth.applyProfileUpdate(user);
      if (!mounted) return;
      await _load();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            banner ? l.profileBannerUpdated : l.profilePhotoUpdated,
          ),
        ),
      );
    } on ApiException catch (error) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              error.errorFor(banner ? 'banner' : 'avatar') ??
                  error.serverMessage ??
                  (banner ? l.profileBannerFailed : l.profilePhotoFailed),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              banner ? l.profileBannerFailed : l.profilePhotoFailed,
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingImage = false);
    }
  }

  /// Runs one profile action at a time and always tells the user if it failed.
  Future<bool> _act(
    Future<void> Function() action, {
    String? forbiddenMessage,
  }) async {
    if (_busy) return false;
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await action();
      return true;
    } catch (error) {
      if (mounted) {
        final forbidden = error is ApiException && error.statusCode == 403;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              forbidden && forbiddenMessage != null
                  ? forbiddenMessage
                  : l.profileActionFailed,
            ),
          ),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _follow() async {
    final current = _profile!;
    await _act(() async {
      final updated = await _repo.follow(current.id, !current.isFollowing);
      if (mounted) setState(() => _profile = updated);
    });
  }

  Future<void> _unfriend() async {
    final profile = _profile;
    if (profile?.friendshipStatus != 'accepted') return;
    if (!await confirmRemoveFriend(context, profile!.name) || !mounted) return;
    if (await _act(() => _repo.removeFriend(profile.id)) && mounted) {
      await _load();
    }
  }

  Future<void> _respondFriend(bool accept) async {
    final done = await _act(() async {
      final request = (await _repo.friendRequests())
          .where((request) => request.user.id == widget.userId)
          .firstOrNull;
      // Already answered elsewhere: the reload below shows the real state.
      if (request != null) {
        await _repo.respondFriendRequest(request.id, accept);
      }
    });
    if (done && mounted) await _load();
  }

  Future<void> _block() async {
    final profile = _profile!;
    final l = AppLocalizations.of(context);
    if (!profile.isBlocked) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l.profileBlockTitle(profile.name)),
          content: Text(l.profileBlockBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l.commonCancel),
            ),
            FilledButton(
              key: const ValueKey('profile-block-confirm'),
              style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(l.profileBlock),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    if (await _act(() => _repo.block(profile.id, !profile.isBlocked)) &&
        mounted) {
      await _load();
    }
  }

  Future<void> _showProfileSettings() async {
    final l = AppLocalizations.of(context);
    final profile = _profile;
    if (profile == null) return;
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: Text(l.profileSettingsTitle)),
            if (!profile.blockedBy &&
                !profile.isBlocked &&
                profile.friendshipStatus == 'accepted')
              ListTile(
                key: const ValueKey('profile-remove-friend'),
                leading: const Icon(Icons.person_remove_outlined),
                title: Text(l.socialRemoveFriend),
                onTap: _busy
                    ? null
                    : () => Navigator.pop(sheetContext, 'unfriend'),
              ),
            if (profile.friendRequestDirection == 'received')
              ListTile(
                key: const ValueKey('profile-decline-friend'),
                leading: const Icon(Icons.person_off_outlined),
                title: Text(l.socialDecline),
                onTap: () => Navigator.pop(sheetContext, 'decline'),
              ),
            ListTile(
              leading: const Icon(Icons.block_rounded),
              title: Text(
                profile.isBlocked ? l.profileUnblock : l.profileBlock,
              ),
              onTap: () => Navigator.pop(sheetContext, 'block'),
            ),
            ListTile(
              leading: const Icon(Icons.flag_outlined),
              title: Text(l.profileReport),
              onTap: () => Navigator.pop(sheetContext, 'report'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (action == 'unfriend') await _unfriend();
    if (action == 'decline') await _respondFriend(false);
    if (action == 'block') await _block();
    if (action == 'report') await _report();
  }

  Future<void> _addFriend() async {
    final l10n = AppLocalizations.of(context);
    if (!await _act(() => _repo.sendFriendRequest(widget.userId)) || !mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.socialRequestSent)));
    await _load();
  }

  Future<void> _message() async {
    await _act(() async {
      final auth = AuthScope.of(context);
      final conversation = await DirectMessageRepository(
        auth.api,
        currentUserId: auth.publicId,
      ).start(widget.userId);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ConversationScreen(conversation: conversation),
        ),
      );
    }, forbiddenMessage: AppLocalizations.of(context).profileMessagesClosed);
  }

  Future<void> _watchGame() async {
    final game = _profile?.activeGame;
    if (_busy || game == null) return;
    setState(() => _busy = true);
    try {
      final auth = AuthScope.of(context);
      final room = await RoomRepository(
        auth.api,
        currentUserId: auth.publicId,
      ).join(game.roomId, asAudience: true);
      if (!mounted) return;
      final screen = switch (game.game) {
        'pool' => RoomPoolScreen(room: room, spectatorOnly: true),
        'ludo' => LudoScreen(room: room, spectatorOnly: true),
        'cards' => ColorClashScreen(room: room, spectatorOnly: true),
        _ => null,
      };
      if (screen == null) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          settings: RouteSettings(name: '/games/${game.game}'),
          builder: (_) => screen,
        ),
      );
      if (mounted) await _load();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).profileWatchUnavailable),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _report() async {
    final l10n = AppLocalizations.of(context);
    var reason = 'harassment';
    var details = '';
    final sent = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          scrollable: true,
          title: Text(l10n.profileReport),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: reason,
                decoration: InputDecoration(
                  labelText: l10n.profileReportReason,
                ),
                items:
                    [
                          ('harassment', l10n.profileReportHarassment),
                          ('spam', l10n.profileReportSpam),
                          ('impersonation', l10n.profileReportImpersonation),
                          ('inappropriate', l10n.profileReportInappropriate),
                          ('other', l10n.profileReportOther),
                        ]
                        .map(
                          (item) => DropdownMenuItem(
                            value: item.$1,
                            child: Text(item.$2),
                          ),
                        )
                        .toList(),
                onChanged: (value) => setDialogState(() => reason = value!),
              ),
              const SizedBox(height: 12),
              TextField(
                onChanged: (value) => details = value,
                maxLength: 1000,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: l10n.profileReportDetails,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l10n.commonCancel),
            ),
            RaisedActionButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(l10n.profileReport),
            ),
          ],
        ),
      ),
    );
    if (sent != true || !mounted) return;
    if (await _act(() => _repo.report(widget.userId, reason, details.trim())) &&
        mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.profileReportSent)));
    }
  }

  Future<void> _loadMoments({bool more = false}) async {
    if (_momentsLoading) return;
    setState(() {
      _momentsLoading = true;
      _momentsFailed = false;
    });
    try {
      final posts = await MomentRepository(AuthScope.of(context).api).feed(
        'explore',
        before: more ? _momentsNext : null,
        userId: widget.userId,
      );
      if (mounted) {
        setState(() {
          _moments = more ? [..._moments, ...posts.items] : posts.items;
          _momentsNext = posts.next;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _momentsFailed = true);
    } finally {
      if (mounted) setState(() => _momentsLoading = false);
    }
  }

  Future<void> _openMoment(MomentPost post) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => MomentsScreen(postId: post.id, initialPost: post),
      ),
    );
    if (mounted) await _loadMoments();
  }

  Future<void> _openRoom(ProfileRoom profileRoom) async {
    try {
      final auth = AuthScope.of(context);
      final room = await RoomRepository(
        auth.api,
        currentUserId: auth.publicId,
      ).show(profileRoom.id);
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(builder: (_) => RoomScreen(room: room)),
      );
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

  Widget _sectionTitle(String title) => Padding(
    padding: const EdgeInsetsDirectional.only(top: 24, bottom: 12),
    child: Text(
      title,
      style: Theme.of(context).textTheme.titleLarge
          ?.copyWith(fontWeight: FontWeight.w700),
    ),
  );

  Widget _emptyNote(IconData icon, String text) {
    final palette = AppPalette.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(icon, size: 22, color: palette.textTertiary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: TextStyle(color: palette.textSecondary)),
          ),
        ],
      ),
    );
  }

  String _relationshipName(String type, AppLocalizations l) => switch (type) {
    'dating' => l.relationshipDating,
    'engaged' => l.relationshipEngaged,
    'married' => l.relationshipMarried,
    'brotherhood' => l.relationshipBrotherhood,
    _ => type,
  };

  Future<void> _requestRelationship(String partnerId) async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final type = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: Text(l.relationshipRequestTitle)),
            for (final value in ['dating', 'engaged', 'married', 'brotherhood'])
              ListTile(
                key: ValueKey('relationship-type-$value'),
                title: Text(_relationshipName(value, l)),
                onTap: () => Navigator.pop(sheetContext, value),
              ),
          ],
        ),
      ),
    );
    if (type == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await _repo.requestRelationship(partnerId, type);
      if (mounted) await _load();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.relationshipUnavailable)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _actRelationship(
    ProfileRelationship relationship,
    String action,
  ) async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    if (action == 'end' &&
        await showDialog<bool>(
              context: context,
              builder: (dialogContext) => AlertDialog(
                title: Text(l.relationshipEndConfirm),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    child: Text(l.commonCancel),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(dialogContext, true),
                    child: Text(l.relationshipEnd),
                  ),
                ],
              ),
            ) !=
            true) {
      return;
    }
    if (!mounted) return;
    setState(() => _busy = true);
    try {
      await _repo.respondRelationship(relationship.id, action);
      if (mounted) await _load();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.relationshipUnavailable)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _relationships(SocialProfile profile, AppLocalizations l) {
    final viewerId = AuthScope.of(context).publicId;
    final withViewer = profile.relationships
        .where((relationship) => relationship.partner.id == viewerId)
        .firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(l.profileRelationships),
        if (profile.relationships.isEmpty)
          _emptyNote(
            Icons.favorite_outline_rounded,
            l.relationshipNoConnections,
          ),
        for (final relationship in profile.relationships)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 8),
            child: _ConnectionCard(
              tint: _relationshipTint(relationship.type),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: () => _openProfile(relationship.partner.id),
                      child: Row(
                        children: [
                          _PairedAvatars(
                            left: _asUser(profile),
                            right: relationship.partner,
                            tint: _relationshipTint(relationship.type),
                            icon: relationship.type == 'brotherhood'
                                ? Icons.handshake_rounded
                                : Icons.favorite_rounded,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  relationship.partner.name,
                                  textDirection: directionOf(
                                    relationship.partner.name,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _relationshipName(relationship.type, l),
                                  style: TextStyle(
                                    color: AppPalette.of(context).textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (relationship.status == 'pending' ||
                        relationship.pendingType != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        (relationship.status == 'pending'
                                ? (relationship.requestedByMe
                                      ? l.relationshipPendingOutgoing
                                      : l.relationshipPendingIncoming)
                                : (relationship.changeRequestedByMe
                                      ? l.relationshipChangeOutgoing
                                      : l.relationshipChangeIncoming)) +
                            (relationship.pendingType == null
                                ? ''
                                : ' → ${_relationshipName(relationship.pendingType!, l)}'),
                        style: TextStyle(
                          color: AppPalette.of(context).textSecondary,
                        ),
                      ),
                    ],
                    if (profile.isMe ||
                        relationship.partner.id == viewerId) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          if (relationship.status == 'pending') ...[
                            if (relationship.requestedByMe)
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () =>
                                          _actRelationship(relationship, 'end'),
                                child: Text(l.relationshipCancel),
                              )
                            else ...[
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () => _actRelationship(
                                        relationship,
                                        'accept',
                                      ),
                                child: Text(l.relationshipAccept),
                              ),
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () => _actRelationship(
                                        relationship,
                                        'decline',
                                      ),
                                child: Text(l.relationshipDecline),
                              ),
                            ],
                          ] else if (relationship.pendingType != null) ...[
                            if (relationship.changeRequestedByMe)
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () => _actRelationship(
                                        relationship,
                                        'cancel_change',
                                      ),
                                child: Text(l.relationshipCancel),
                              )
                            else ...[
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () => _actRelationship(
                                        relationship,
                                        'accept',
                                      ),
                                child: Text(l.relationshipAccept),
                              ),
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () => _actRelationship(
                                        relationship,
                                        'decline',
                                      ),
                                child: Text(l.relationshipDecline),
                              ),
                            ],
                          ] else ...[
                            TextButton(
                              onPressed: _busy
                                  ? null
                                  : () => _requestRelationship(
                                      profile.isMe
                                          ? relationship.partner.id
                                          : profile.id,
                                    ),
                              child: Text(l.relationshipChange),
                            ),
                            TextButton(
                              onPressed: _busy
                                  ? null
                                  : () => _actRelationship(relationship, 'end'),
                              child: Text(l.relationshipEnd),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        if (!profile.isMe &&
            !profile.isBlocked &&
            !profile.blockedBy &&
            withViewer == null)
          OutlinedButton.icon(
            key: const ValueKey('relationship-request'),
            onPressed: _busy ? null : () => _requestRelationship(profile.id),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: AppPalette.of(context).line),
            ),
            icon: const Icon(Icons.favorite_outline_rounded),
            label: Text(l.relationshipRequest),
          ),
      ],
    );
  }

  AppUser _asUser(SocialProfile profile) => AppUser(
    id: profile.id,
    name: profile.name,
    level: profile.level,
    avatarUrl: profile.avatarUrl,
    avatarFrame: profile.avatarFrame,
    isOnline: profile.isOnline,
  );

  static Color _relationshipTint(String type) =>
      type == 'brotherhood' ? AppColors.accent : AppColors.levelPink;

  Widget _giftWall(SocialProfile profile) {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final palette = AppPalette.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final gift in profile.gifts)
            Container(
              width: ((constraints.maxWidth - 24) / 4).floorToDouble(),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color.alphaBlend(
                      AppColors.gold.withValues(alpha: .16),
                      palette.surface,
                    ),
                    palette.surface,
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Text(gift.emoji, style: const TextStyle(fontSize: 30)),
                  const SizedBox(height: 4),
                  Text(
                    arabic ? gift.nameAr : gift.nameEn,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11),
                  ),
                  Text(
                    '×${ProfileStatStrip.compact(gift.receivedCount)}',
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: palette.light
                          ? palette.textPrimary
                          : AppColors.gold,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _about(SocialProfile profile, AppLocalizations l) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _relationships(profile, l),
        _sectionTitle(l.profileGiftsReceived),
        if (profile.gifts.isEmpty)
          _emptyNote(Icons.card_giftcard_rounded, l.profileNoGifts)
        else
          _giftWall(profile),
        _sectionTitle(l.profileChatRooms),
        if (profile.rooms.isEmpty)
          _emptyNote(Icons.graphic_eq_rounded, l.profileNoRooms)
        else
          SizedBox(
            height: 126,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: profile.rooms.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final room = profile.rooms[index];
                return SizedBox(
                  width: 100,
                  child: InkWell(
                    key: ValueKey('profile-room-${room.id}'),
                    onTap: () => _openRoom(room),
                    borderRadius: BorderRadius.circular(14),
                    child: Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: room.imageUrl == null
                              ? Container(
                                  width: 90,
                                  height: 90,
                                  color: AppPalette.of(context).surfaceAlt,
                                  child: const Icon(Icons.graphic_eq_rounded),
                                )
                              : BlurredNetworkImage(
                                  url: room.imageUrl!,
                                  width: 90,
                                  height: 90,
                                  fit: BoxFit.cover,
                                  error: Container(
                                    width: 90,
                                    height: 90,
                                    color: AppPalette.of(context).surfaceAlt,
                                    child: const Icon(Icons.graphic_eq_rounded),
                                  ),
                                ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          room.name,
                          textDirection: directionOf(room.name),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        _sectionTitle(l.profileGameStats),
        if (profile.gameStats.isEmpty)
          _emptyNote(Icons.sports_esports_outlined, l.profileNoGames)
        else
          LayoutBuilder(
            builder: (context, constraints) => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final stat in profile.gameStats)
                  SizedBox(
                    width: (constraints.maxWidth - 8) / 2,
                    child: Material(
                      color: AppPalette.of(context).surface,
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Row(
                          children: [
                            GameArtwork(game: stat.game),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _gameName(stat.game, l),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    l.profileMatches(stat.matchesPlayed),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: AppPalette.of(context)
                                          .textSecondary,
                                      fontSize: 11,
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
              ],
            ),
          ),
      ],
    );
  }

  String _gameName(String game, AppLocalizations l) => switch (game) {
    'pool' => l.poolTitle,
    'ludo' => l.ludoTitle,
    'cards' => l.cardsTitle,
    _ => game,
  };

  Widget _momentsView(AppLocalizations l) {
    if (_moments.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 20),
        child: _momentsLoading
            ? const Center(child: CircularProgressIndicator())
            : _momentsFailed
            ? Column(
                children: [
                  Text(l.errorNetwork, textAlign: TextAlign.center),
                  TextButton(
                    onPressed: _loadMoments,
                    child: Text(l.engagementRetry),
                  ),
                ],
              )
            : _emptyNote(Icons.auto_awesome_outlined, l.profileNoMoments),
      );
    }
    return Column(
      children: [
        for (final post in _moments)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Material(
              color: AppPalette.of(context).surface,
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: ValueKey('profile-moment-${post.id}'),
                onTap: () => _openMoment(post),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (post.imageUrl != null)
                      BlurredNetworkImage(
                        url: post.imageUrl!,
                        height: 190,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        error: const BlurredImagePlaceholder(),
                      ),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            post.caption,
                            textDirection: directionOf(post.caption),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(
                                Icons.favorite_outline_rounded,
                                size: 16,
                              ),
                              const SizedBox(width: 4),
                              Text('${post.likes}'),
                              const SizedBox(width: 16),
                              const Icon(
                                Icons.chat_bubble_outline_rounded,
                                size: 16,
                              ),
                              const SizedBox(width: 4),
                              Text('${post.comments}'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (_momentsNext != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: TextButton(
              key: const ValueKey('profile-moments-more'),
              onPressed: _momentsLoading
                  ? null
                  : () => _loadMoments(more: true),
              child: Text(
                _momentsFailed ? l.engagementRetry : l.profileShowMore,
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final profile = _profile;
    if (widget.compact) return _compactProfile(l10n, profile);
    final palette = AppPalette.of(context);
    final inPanel = widget.onPanelClose != null;
    final topInset = MediaQuery.paddingOf(context).top;
    // White controls over the cover; normal ones once the sheet reaches the bar.
    final overCover = profile != null && !_scrolled;
    return Scaffold(
      resizeToAvoidBottomInset: !inPanel,
      extendBodyBehindAppBar: profile != null,
      appBar: AppBar(
        backgroundColor: overCover ? Colors.transparent : palette.bg,
        iconTheme: overCover ? const IconThemeData(color: Colors.white) : null,
        actionsIconTheme: overCover
            ? const IconThemeData(color: Colors.white)
            : null,
        systemOverlayStyle: overCover ? SystemUiOverlayStyle.light : null,
        leading: widget.onPanelBack == null
            ? null
            : widget.panelCanGoBack
            ? BackButton(
                key: const ValueKey('room-profile-back'),
                onPressed: widget.onPanelBack,
              )
            : CloseButton(
                key: const ValueKey('room-profile-close'),
                onPressed: widget.onPanelBack,
              ),
        title: overCover ? null : Text(profile?.name ?? l10n.profileTitle),
        actions: [
          if (profile?.isMe == true &&
              !widget.inRoom &&
              widget.onPanelBack == null)
            IconButton(
              key: const ValueKey('profile-edit'),
              tooltip: l10n.profileEdit,
              onPressed: _busy || _uploadingImage
                  ? null
                  : () => _editOwnProfile(profile!),
              icon: const Icon(Icons.edit_outlined),
            ),
          if (profile != null && !profile.isMe)
            IconButton(
              key: const ValueKey('profile-more'),
              tooltip: l10n.profileSettingsTitle,
              onPressed: _showProfileSettings,
              icon: const Icon(Icons.more_horiz_rounded),
            ),
          if (widget.onPanelClose != null && widget.panelCanGoBack)
            CloseButton(
              key: const ValueKey('room-profile-close'),
              onPressed: widget.onPanelClose,
            ),
        ],
      ),
      bottomNavigationBar: profile == null ? null : _actionBar(profile, l10n),
      body: profile == null
          ? _profileLoadState(l10n)
          : NotificationListener<ScrollUpdateNotification>(
              onNotification: (notification) {
                if (notification.depth != 0) return false;
                final scrolled = notification.metrics.pixels > 130;
                if (scrolled != _scrolled) {
                  setState(() => _scrolled = scrolled);
                }
                return false;
              },
              child: ListView(
                key: const ValueKey('personal-profile-content'),
                padding: EdgeInsets.only(
                  bottom: 28 + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  ProfileIdentityHeader(
                    user: _asUser(profile),
                    bannerUrl: profile.bannerUrl,
                    bio: profile.bio,
                    countryCode: profile.countryCode,
                    joinedYear: profile.joinedAt?.year,
                    coverHeight: 196 + topInset,
                    uploading: _uploadingImage,
                    idKey: const ValueKey('public-profile-id-copy'),
                    avatarKey: const ValueKey('profile-hero-avatar-edit'),
                    bannerKey: const ValueKey('profile-hero-banner-edit'),
                    onCopyId: () => _copyId(profile.id),
                    onAvatarTap: profile.isMe && !_uploadingImage
                        ? () => _pickProfileImage(banner: false)
                        : null,
                    onBannerTap: profile.isMe && !_uploadingImage
                        ? () => _pickProfileImage(banner: true)
                        : null,
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ProfileStatStrip(
                          stats: [
                            for (final stat in [
                              (
                                'following',
                                profile.following,
                                l10n.profileFollowing,
                                2,
                              ),
                              (
                                'followers',
                                profile.followers,
                                l10n.profileFollowers,
                                1,
                              ),
                              (
                                'friends',
                                _friendsCount,
                                l10n.profileFriends,
                                0,
                              ),
                            ])
                              (
                                key: ValueKey('public-profile-${stat.$1}'),
                                value: stat.$2,
                                label: stat.$3,
                                onTap: profile.blockedBy || profile.isBlocked
                                    ? null
                                    : () => _openSocialTab(stat.$4),
                              ),
                          ],
                        ),
                        if (profile.friendshipStatus == 'accepted' &&
                            profile.activeGame != null) ...[
                          const SizedBox(height: 12),
                          Material(
                            color: AppColors.primary.withValues(alpha: .16),
                            borderRadius: BorderRadius.circular(18),
                            clipBehavior: Clip.antiAlias,
                            child: ListTile(
                              leading: const Icon(
                                Icons.sports_esports_rounded,
                                color: AppColors.primaryAlt,
                              ),
                              title: Text(
                                l10n.profileWatchGame,
                                style: Theme.of(context).textTheme.labelLarge,
                              ),
                              trailing: const Icon(
                                Icons.play_circle_fill_rounded,
                                color: AppColors.primaryAlt,
                              ),
                              onTap: _busy ? null : _watchGame,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _ProfileTab(
                                tabKey: const ValueKey('profile-about-tab'),
                                label: l10n.profileAboutTab,
                                selected: !_showMoments,
                                onTap: () =>
                                    setState(() => _showMoments = false),
                              ),
                            ),
                            Expanded(
                              child: _ProfileTab(
                                tabKey: const ValueKey('profile-moments-tab'),
                                label: l10n.profileMomentsTab(
                                  profile.momentsCount,
                                ),
                                selected: _showMoments,
                                onTap: () {
                                  setState(() => _showMoments = true);
                                  if (_moments.isEmpty) _loadMoments();
                                },
                              ),
                            ),
                          ],
                        ),
                        if (_showMoments)
                          _momentsView(l10n)
                        else
                          _about(profile, l10n),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  /// The one place to act on a profile, always in reach of the thumb.
  Widget? _actionBar(SocialProfile profile, AppLocalizations l) {
    final Widget content;
    if (profile.isMe) {
      if (widget.onGift == null) return null;
      content = SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          key: const ValueKey('profile-send-self-gift'),
          onPressed: widget.onGift,
          icon: const Icon(Icons.card_giftcard_rounded, size: 18),
          label: Text(l.giftSendTitle),
        ),
      );
    } else if (profile.blockedBy) {
      return null;
    } else if (profile.isBlocked) {
      content = SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          key: const ValueKey('profile-unblock'),
          onPressed: _busy ? null : _block,
          child: Text(l.profileUnblock),
        ),
      );
    } else {
      content = _profileActions(profile, l);
    }
    final palette = AppPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.bgElevated,
        border: Border(top: BorderSide(color: palette.divider)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: content,
        ),
      ),
    );
  }

  Widget _profileActions(SocialProfile profile, AppLocalizations l) {
    final friends = profile.friendshipStatus == 'accepted';
    final pending = profile.friendshipStatus == 'pending';
    final received = pending && profile.friendRequestDirection == 'received';
    final (label, icon, action) = friends
        ? (l.messagesNewChat, Icons.chat_bubble_rounded, _message)
        : received
        ? (l.socialAccept, Icons.how_to_reg_rounded, () => _respondFriend(true))
        : pending
        ? (l.socialRequestPending, Icons.schedule_rounded, null)
        : (l.socialAddFriend, Icons.person_add_alt_1_rounded, _addFriend);
    const shape = StadiumBorder();
    const labelStyle = TextStyle(fontSize: 13, fontWeight: FontWeight.w700);
    return Row(
      key: const ValueKey('profile-action-row'),
      children: [
        Expanded(
          flex: 3,
          child: FilledButton.icon(
            key: const ValueKey('profile-primary-action'),
            onPressed: _busy ? null : action,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: shape,
            ),
            icon: Icon(icon, size: 18),
            label: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: labelStyle,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: Tooltip(
            message: profile.isFollowing ? l.profileUnfollow : l.profileFollow,
            child: OutlinedButton(
              key: const ValueKey('profile-follow'),
              onPressed: _busy ? null : _follow,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                side: BorderSide(color: AppPalette.of(context).line),
                shape: shape,
              ),
              child: Text(
                profile.isFollowing ? l.profileFollowing : l.profileFollow,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: labelStyle.copyWith(
                  color: AppPalette.of(context).textPrimary,
                ),
              ),
            ),
          ),
        ),
        if (!friends) ...[
          const SizedBox(width: 8),
          IconButton.filledTonal(
            key: const ValueKey('profile-message'),
            tooltip: l.messagesNewChat,
            style: IconButton.styleFrom(
              backgroundColor: AppPalette.of(context).surfaceHigh,
              foregroundColor: AppPalette.of(context).textPrimary,
            ),
            onPressed: _busy ? null : _message,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 20),
          ),
        ],
        if (widget.onGift != null) ...[
          const SizedBox(width: 8),
          IconButton.filledTonal(
            key: const ValueKey('profile-send-gift'),
            tooltip: l.giftSendTitle,
            style: IconButton.styleFrom(
              backgroundColor: AppColors.gold,
              foregroundColor: AppColors.surface,
            ),
            onPressed: _busy ? null : widget.onGift,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: const Icon(Icons.card_giftcard_rounded, size: 21),
          ),
        ],
      ],
    );
  }

  Widget _compactProfile(AppLocalizations l, SocialProfile? profile) {
    if (profile == null) return _profileLoadState(l);
    void openProfile() {
      if (widget.onOpenFullProfile != null) {
        widget.onOpenFullProfile!();
      } else {
        _openProfile(widget.userId);
      }
    }

    final isMe = AuthScope.maybeOf(context)?.publicId == profile.id;
    return Material(
      key: const ValueKey('room-compact-profile'),
      color: AppPalette.of(context).bgElevated,
      child: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 12),
          children: [
            SizedBox(
              height: 94,
              child: Stack(
                children: [
                  Positioned.fill(
                    bottom: 20,
                    child: ProfileBanner(imageUrl: profile.bannerUrl),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: GestureDetector(
                      onTap: openProfile,
                      child: SizedBox(
                        width: 72,
                        height: 72,
                        child: FittedBox(
                          child: _ProfileAvatar(profile: profile),
                        ),
                      ),
                    ),
                  ),
                  if (!isMe)
                    Align(
                      alignment: AlignmentDirectional.topStart,
                      child: IconButton(
                        tooltip: l.profileSettingsTitle,
                        icon: const Icon(Icons.more_horiz_rounded),
                        onPressed: _showProfileSettings,
                      ),
                    ),
                  if (widget.onPanelClose != null)
                    Align(
                      alignment: AlignmentDirectional.topEnd,
                      child: CloseButton(
                        key: const ValueKey('room-profile-close'),
                        onPressed: widget.onPanelClose,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            InkWell(
              key: const ValueKey('room-compact-profile-name'),
              onTap: openProfile,
              child: Text(
                profile.name,
                textAlign: TextAlign.center,
                textDirection: directionOf(profile.name),
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 4),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              children: [
                InkWell(
                  onTap: () => _copyId(profile.id),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l.roomIdLabel(profile.id),
                        style: TextStyle(
                          fontSize: 12,
                          color: AppPalette.of(context).textSecondary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.copy_rounded,
                        size: 12,
                        color: AppPalette.of(context).textSecondary,
                      ),
                    ],
                  ),
                ),
                LevelBadge(level: profile.level),
                Text(
                  profile.isOnline ? l.friendOnline : l.friendOffline,
                  style: TextStyle(
                    fontSize: 12,
                    color: profile.isOnline
                        ? AppColors.accent
                        : AppPalette.of(context).textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final stat in [
                  (profile.following, l.profileFollowing, 2, 'following'),
                  (profile.followers, l.profileFollowers, 1, 'followers'),
                  (_friendsCount, l.profileFriends, 0, 'friends'),
                ])
                  Expanded(
                    child: _Stat(
                      value: stat.$1,
                      label: stat.$2,
                      onTap: profile.blockedBy || profile.isBlocked
                          ? null
                          : () => _openSocialTab(stat.$3),
                      statKey: ValueKey('public-profile-${stat.$4}'),
                    ),
                  ),
              ],
            ),
            if (!isMe) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed:
                          _busy ||
                              profile.isBlocked ||
                              profile.friendshipStatus == 'pending'
                          ? null
                          : profile.friendshipStatus == 'accepted'
                          ? _message
                          : _addFriend,
                      icon: Icon(
                        profile.friendshipStatus == 'accepted'
                            ? Icons.chat_bubble_outline_rounded
                            : Icons.person_add_alt_1_rounded,
                        size: 19,
                      ),
                      label: Text(
                        profile.friendshipStatus == 'accepted'
                            ? l.messagesNewChat
                            : profile.friendshipStatus == 'pending'
                            ? l.socialRequestPending
                            : l.socialAddFriend,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  if (widget.onGift != null) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: profile.isBlocked ? null : widget.onGift,
                        icon: const Icon(Icons.card_giftcard_rounded, size: 19),
                        label: Text(
                          l.giftSendTitle,
                          maxLines: 2,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
            if (profile.bio?.isNotEmpty == true) ...[
              const SizedBox(height: 8),
              Text(
                profile.bio!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                textDirection: directionOf(profile.bio!),
                style: TextStyle(color: AppPalette.of(context).textSecondary),
              ),
            ],
            TextButton.icon(
              key: const ValueKey('room-profile-view-full'),
              onPressed: openProfile,
              icon: const Icon(Icons.account_circle_outlined, size: 18),
              label: Text(l.roomProfileViewFull),
            ),
            if (!profile.blockedBy && !profile.isBlocked)
              _relationships(profile, l),
          ],
        ),
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.profile});
  final SocialProfile profile;
  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: 46,
    backgroundColor: AppColors.primary,
    backgroundImage: profile.avatarUrl == null
        ? null
        : NetworkImage(profile.avatarUrl!),
    child: profile.avatarUrl == null
        ? Text(
            profile.name.isEmpty
                ? '?'
                : profile.name.characters.first.toUpperCase(),
            style: const TextStyle(fontSize: 32, color: Colors.white),
          )
        : null,
  );
}

/// Tinted surface for a couple or a brotherhood.
class _ConnectionCard extends StatelessWidget {
  const _ConnectionCard({required this.tint, required this.child});
  final Color tint;
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: AppPalette.of(context).surface,
    borderRadius: BorderRadius.circular(20),
    clipBehavior: Clip.antiAlias,
    child: Ink(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.centerStart,
          end: AlignmentDirectional.centerEnd,
          colors: [tint.withValues(alpha: .28), tint.withValues(alpha: .04)],
        ),
      ),
      child: child,
    ),
  );
}

class _PairedAvatars extends StatelessWidget {
  const _PairedAvatars({
    required this.left,
    required this.right,
    required this.tint,
    required this.icon,
  });
  final AppUser left;
  final AppUser right;
  final Color tint;
  final IconData icon;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 98,
    height: 52,
    child: Stack(
      alignment: Alignment.center,
      children: [
        PositionedDirectional(
          start: 0,
          child: AvatarCircle(user: left, size: 52),
        ),
        PositionedDirectional(
          end: 0,
          child: AvatarCircle(user: right, size: 52),
        ),
        CircleAvatar(
          radius: 13,
          backgroundColor: tint,
          child: Icon(icon, size: 15, color: Colors.white),
        ),
      ],
    ),
  );
}

class _ProfileTab extends StatelessWidget {
  const _ProfileTab({
    required this.tabKey,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final Key tabKey;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    key: tabKey,
    onTap: onTap,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              color: selected
                  ? AppPalette.of(context).textPrimary
                  : AppPalette.of(context).textSecondary,
            ),
          ),
        ),
        Container(
          height: 4,
          width: 28,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    ),
  );
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.value,
    required this.label,
    this.onTap,
    this.statKey,
  });
  final int value;
  final String label;
  final VoidCallback? onTap;
  final Key? statKey;
  @override
  Widget build(BuildContext context) => InkWell(
    key: statKey,
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Column(
        children: [
          Text('$value', style: Theme.of(context).textTheme.titleLarge),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppPalette.of(context).textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    ),
  );
}
