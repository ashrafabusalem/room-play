import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/api/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../data/social_repository.dart';
import '../../data/moment_repository.dart';
import '../../data/room_country.dart';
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

  Future<void> _follow() async {
    final current = _profile!;
    setState(() => _busy = true);
    try {
      final updated = await _repo.follow(current.id, !current.isFollowing);
      if (mounted) setState(() => _profile = updated);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _unfriend() async {
    if (_profile?.friendshipStatus != 'accepted') return;
    setState(() => _busy = true);
    try {
      await _repo.removeFriend(_profile!.id);
      if (mounted) await _load();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _block() async {
    final profile = _profile!;
    await _repo.block(profile.id, !profile.isBlocked);
    if (mounted) await _load();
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
    if (action == 'block') await _block();
    if (action == 'report') await _report();
  }

  Future<void> _addFriend() async {
    final l10n = AppLocalizations.of(context);
    await _repo.sendFriendRequest(widget.userId);
    await _load();
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.socialRequestSent)));
    }
  }

  Future<void> _message() async {
    setState(() => _busy = true);
    try {
      final auth = AuthScope.of(context);
      final conversation = await DirectMessageRepository(
        auth.api,
        currentUserId: auth.publicId,
      ).start(widget.userId);
      if (mounted) {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ConversationScreen(conversation: conversation),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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
    final details = TextEditingController();
    final sent = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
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
                controller: details,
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
              onPressed: () async {
                await _repo.report(widget.userId, reason, details.text.trim());
                if (dialogContext.mounted) Navigator.pop(dialogContext, true);
              },
              child: Text(l10n.profileReport),
            ),
          ],
        ),
      ),
    );
    details.dispose();
    if (sent == true && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.profileReportSent)));
    }
  }

  Future<void> _loadMoments() async {
    if (_momentsLoading) return;
    setState(() => _momentsLoading = true);
    try {
      final posts = await MomentRepository(AuthScope.of(context).api)
          .feed('explore', userId: widget.userId);
      if (mounted) setState(() => _moments = posts.items);
    } catch (_) {
      if (mounted) setState(() => _moments = const []);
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
    child: Text(title, style: Theme.of(context).textTheme.titleLarge),
  );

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
          Text(
            l.relationshipNoConnections,
            style: TextStyle(color: AppPalette.of(context).textSecondary),
          ),
        for (final relationship in profile.relationships)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 8),
            child: Material(
              color: AppPalette.of(context).surfaceAlt,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: () => _openProfile(relationship.partner.id),
                      child: Row(
                        children: [
                          AvatarCircle(user: relationship.partner, size: 42),
                          const SizedBox(width: 10),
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
                                ),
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
            icon: const Icon(Icons.favorite_outline_rounded),
            label: Text(l.relationshipRequest),
          ),
      ],
    );
  }

  Widget _about(SocialProfile profile, AppLocalizations l) {
    final language = Localizations.localeOf(context).languageCode;
    final flag = profile.countryCode == null
        ? null
        : RoomCountry(
            code: profile.countryCode!,
            nameEn: '',
            nameAr: '',
            roomCount: 0,
          ).flag;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (flag != null || profile.joinedAt != null) ...[
          _sectionTitle(l.profileDetails),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (flag != null)
                Chip(label: Text('$flag ${profile.countryCode}')),
              if (profile.joinedAt != null)
                Chip(label: Text(l.profileMemberSince(profile.joinedAt!.year))),
              LevelBadge(level: profile.level),
            ],
          ),
        ],
        _relationships(profile, l),
        _sectionTitle(l.profileChatRooms),
        if (profile.rooms.isEmpty)
          Text(
            l.profileNoRooms,
            style: TextStyle(color: AppPalette.of(context).textSecondary),
          )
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
          Text(
            l.profileNoGames,
            style: TextStyle(color: AppPalette.of(context).textSecondary),
          )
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
                      color: AppPalette.of(context).surfaceAlt,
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
        _sectionTitle(l.profileGiftsReceived),
        if (profile.gifts.isEmpty)
          Text(
            l.profileNoGifts,
            style: TextStyle(color: AppPalette.of(context).textSecondary),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final gift in profile.gifts)
                Container(
                  width: 104,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppPalette.of(context).surfaceAlt,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Text(gift.emoji, style: const TextStyle(fontSize: 30)),
                      Text(
                        language == 'ar' ? gift.nameAr : gift.nameEn,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '×${gift.receivedCount}',
                        style: TextStyle(
                          color: AppPalette.of(context).textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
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
    if (_momentsLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_moments.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 20),
        child: Text(
          l.profileNoMoments,
          style: TextStyle(color: AppPalette.of(context).textSecondary),
        ),
      );
    }
    return Column(
      children: [
        for (final post in _moments)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Material(
              color: AppPalette.of(context).surfaceAlt,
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
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final profile = _profile;
    if (widget.compact) return _compactProfile(l10n, profile);
    return Scaffold(
      resizeToAvoidBottomInset: widget.onPanelClose == null,
      appBar: AppBar(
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
        title: Text(
          profile?.isMe == true
              ? l10n.profilePersonalTitle
              : profile?.name ?? l10n.profileTitle,
        ),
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
      body: profile == null
          ? _profileLoadState(l10n)
          : ListView(
              key: const ValueKey('personal-profile-content'),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
              children: [
                ProfileIdentityHeader(
                  user: AppUser(
                    id: profile.id,
                    name: profile.name,
                    level: profile.level,
                    avatarUrl: profile.avatarUrl,
                    avatarFrame: profile.avatarFrame,
                    isOnline: profile.isOnline,
                  ),
                  showPresence: true,
                  bannerUrl: profile.bannerUrl,
                  bio: profile.bio,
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
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Expanded(
                      child: _Stat(
                        value: profile.following,
                        label: l10n.profileFollowing,
                        onTap: profile.blockedBy || profile.isBlocked
                            ? null
                            : () => _openSocialTab(2),
                        statKey: const ValueKey('public-profile-following'),
                      ),
                    ),
                    Expanded(
                      child: _Stat(
                        value: profile.followers,
                        label: l10n.profileFollowers,
                        onTap: profile.blockedBy || profile.isBlocked
                            ? null
                            : () => _openSocialTab(1),
                        statKey: const ValueKey('public-profile-followers'),
                      ),
                    ),
                    Expanded(
                      child: _Stat(
                        value: _friendsCount,
                        label: l10n.profileFriends,
                        onTap: profile.blockedBy || profile.isBlocked
                            ? null
                            : () => _openSocialTab(0),
                        statKey: const ValueKey('public-profile-friends'),
                      ),
                    ),
                  ],
                ),
                if (!profile.isMe && !profile.blockedBy) ...[
                  const SizedBox(height: 20),
                  _profileActions(profile, l10n),
                ],
                if (profile.isMe && widget.onGift != null) ...[
                  const SizedBox(height: 16),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FilledButton.icon(
                      key: const ValueKey('profile-send-self-gift'),
                      onPressed: widget.onGift,
                      icon: const Icon(Icons.card_giftcard_rounded, size: 18),
                      label: Text(l10n.giftSendTitle),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _ProfileTab(
                        tabKey: const ValueKey('profile-about-tab'),
                        label: l10n.profileAboutTab,
                        selected: !_showMoments,
                        onTap: () => setState(() => _showMoments = false),
                      ),
                    ),
                    Expanded(
                      child: _ProfileTab(
                        tabKey: const ValueKey('profile-moments-tab'),
                        label: l10n.profileMomentsTab(profile.momentsCount),
                        selected: _showMoments,
                        onTap: () {
                          setState(() => _showMoments = true);
                          if (_moments.isEmpty) _loadMoments();
                        },
                      ),
                    ),
                  ],
                ),
                if (_showMoments) _momentsView(l10n) else _about(profile, l10n),
              ],
            ),
    );
  }

  Widget _profileActions(SocialProfile profile, AppLocalizations l) {
    final friends = profile.friendshipStatus == 'accepted';
    final pending = profile.friendshipStatus == 'pending';
    final unavailable = _busy || profile.isBlocked;
    return Column(
      children: [
        Row(
          key: const ValueKey('profile-action-row'),
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              flex: 3,
              child: FilledButton.icon(
                key: const ValueKey('profile-primary-action'),
                onPressed: unavailable || pending
                    ? null
                    : friends
                    ? _message
                    : _addFriend,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: Icon(
                  friends
                      ? Icons.chat_bubble_outline_rounded
                      : pending
                      ? Icons.schedule_rounded
                      : Icons.person_add_alt_1_rounded,
                  size: 18,
                ),
                label: Text(
                  friends
                      ? l.messagesNewChat
                      : pending
                      ? (profile.friendRequestDirection == 'received'
                            ? l.socialRequestReceived
                            : l.socialRequestPending)
                      : l.socialAddFriend,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: Tooltip(
                message: profile.isFollowing
                    ? l.profileUnfollow
                    : l.profileFollow,
                child: OutlinedButton(
                  key: const ValueKey('profile-follow'),
                  onPressed: unavailable ? null : _follow,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 12,
                    ),
                    side: BorderSide(color: AppPalette.of(context).line),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    profile.isFollowing ? l.profileFollowing : l.profileFollow,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppPalette.of(context).textPrimary,
                    ),
                  ),
                ),
              ),
            ),
            if (widget.onGift != null) ...[
              const SizedBox(width: 8),
              IconButton.filledTonal(
                key: const ValueKey('profile-send-gift'),
                tooltip: l.giftSendTitle,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
                onPressed: unavailable ? null : widget.onGift,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: const Icon(Icons.card_giftcard_rounded, size: 21),
              ),
            ],
          ],
        ),
        if (friends && profile.activeGame != null)
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            leading: const Icon(
              Icons.sports_esports_outlined,
              color: AppColors.primary,
            ),
            title: Text(
              l.profileWatchGame,
              style: Theme.of(context).textTheme.labelLarge,
            ),
            trailing: const Icon(Icons.play_circle_outline_rounded),
            onTap: unavailable ? null : _watchGame,
          ),
      ],
    );
  }

  Widget _compactProfile(AppLocalizations l, SocialProfile? profile) {
    if (profile == null) {
      return const Center(child: CircularProgressIndicator());
    }
    void openProfile() {
      if (widget.onOpenFullProfile != null) {
        widget.onOpenFullProfile!();
      } else {
        _openProfile(widget.userId);
      }
    }

    return Material(
      key: const ValueKey('room-compact-profile'),
      color: AppPalette.of(context).bgElevated,
      child: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 12),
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
                  Align(
                    alignment: AlignmentDirectional.topEnd,
                    child: IconButton(
                      tooltip: l.profileSettingsTitle,
                      icon: const Icon(Icons.more_horiz_rounded),
                      onPressed: _showProfileSettings,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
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
            Center(
              child: TextButton.icon(
                onPressed: () => _copyId(profile.id),
                icon: const Icon(Icons.copy_rounded, size: 13),
                label: Text(l.roomIdLabel(profile.id)),
              ),
            ),
            Center(
              child: Text(
                profile.isOnline ? l.friendOnline : l.friendOffline,
                style: TextStyle(
                  fontSize: 11,
                  color: profile.isOnline
                      ? AppColors.accent
                      : AppPalette.of(context).textSecondary,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Center(child: LevelBadge(level: profile.level)),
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
              fontSize: 13,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected
                  ? AppPalette.of(context).textPrimary
                  : AppPalette.of(context).textSecondary,
            ),
          ),
        ),
        Container(
          height: 2,
          color: selected ? AppColors.primary : AppPalette.of(context).divider,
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
