import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/api/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../data/moment_repository.dart';
import '../../data/models.dart';
import '../../data/social_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../../widgets/blurred_network_image.dart';
import '../../widgets/common.dart';
import '../auth/auth_controller.dart';
import '../profile/public_profile_screen.dart';

MomentRepository _repository(BuildContext c) =>
    MomentRepository(AuthScope.of(c).api);
void _error(BuildContext c) => ScaffoldMessenger.of(c)
    .showSnackBar(SnackBar(content: Text(AppLocalizations.of(c).momentsError)));
// These boxes are dark in both themes, so what is typed in them is light.
const _momentText = TextStyle(color: AppColors.textPrimary);
InputDecoration _momentInput(String hint) => InputDecoration(
  hintText: hint,
  hintStyle: const TextStyle(color: AppColors.textSecondary),
  fillColor: AppColors.bgElevated,
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: AppColors.line),
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: AppColors.line),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: AppColors.primaryAlt),
  ),
);
Future<bool> _confirm(BuildContext c) async {
  final l = AppLocalizations.of(c);
  return await showDialog<bool>(
        context: c,
        builder: (c) => AlertDialog(
          title: Text(l.momentsDeleteConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(l.commonCancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(l.momentsDelete),
            ),
          ],
        ),
      ) ??
      false;
}

class MomentsScreen extends StatefulWidget {
  const MomentsScreen({super.key, this.postId, this.initialPost});
  final int? postId;
  final MomentPost? initialPost;
  @override
  State<MomentsScreen> createState() => _MomentsScreenState();
}

class _MomentsScreenState extends State<MomentsScreen> {
  List<MomentPost> _posts = [];
  String _feed = 'explore';
  int? _next;
  bool _started = false, _loading = false, _failed = false;
  final Set<int> _busy = {};
  final Set<String> _friendBusy = {};
  @override
  void initState() {
    super.initState();
    if (widget.initialPost != null) _posts = [widget.initialPost!];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
    }
  }

  Future<void> _load({bool more = false}) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      if (widget.postId != null) {
        final post = await _repository(context).find(widget.postId!);
        if (mounted) {
          setState(() {
            _posts = [post];
            _next = null;
          });
        }
        return;
      }
      final page = await _repository(context)
          .feed(_feed, before: more ? _next : null);
      if (mounted) {
        setState(() {
          _posts = more ? [..._posts, ...page.items] : page.items;
          _next = page.next;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _profile(AppUser u) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PublicProfileScreen(userId: u.id),
      ),
    );
    if (mounted) {
      await _load(); // Apply follow/block changes immediately on return.
    }
  }

  Future<void> _addFriend(AppUser user) async {
    if (_friendBusy.contains(user.id)) return;
    setState(() => _friendBusy.add(user.id));
    try {
      await SocialRepository(AuthScope.of(context).api)
          .sendFriendRequest(user.id);
      if (!mounted) return;
      setState(() {
        _posts = [
          for (final post in _posts)
            if (post.author.id == user.id)
              post.withFriendship('pending', 'sent')
            else
              post,
        ];
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).socialRequestSent)),
      );
    } catch (_) {
      if (mounted) _error(context);
    } finally {
      if (mounted) setState(() => _friendBusy.remove(user.id));
    }
  }

  Future<void> _action(MomentPost p, String action) async {
    if (_busy.contains(p.id)) return;
    if (action == 'delete' && !await _confirm(context)) return;
    if (!mounted) return;
    if (action == 'report') {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => _ReportScreen(postId: p.id)),
      );
      return;
    }
    if (action == 'edit') {
      await _edit(p);
      return;
    }
    setState(() {
      _busy.add(p.id);
      if (action == 'like') {
        _posts = [
          for (final v in _posts)
            if (v.id == p.id) v.withLike(!v.liked) else v,
        ];
      }
    });
    try {
      final repo = _repository(context);
      if (action == 'delete') {
        await repo.delete(p.id);
        if (mounted) {
          setState(() => _posts.removeWhere((v) => v.id == p.id));
          if (widget.postId != null) Navigator.of(context).pop(true);
        }
      } else {
        final updated = await repo.like(p);
        if (mounted) {
          setState(
            () => _posts = [
              for (final v in _posts)
                if (v.id == p.id) updated else v,
            ],
          );
        }
      }
    } catch (_) {
      if (mounted) {
        if (action == 'like') {
          setState(
            () => _posts = [
              for (final v in _posts)
                if (v.id == p.id) p else v,
            ],
          );
        }
        _error(context);
      }
    } finally {
      if (mounted) setState(() => _busy.remove(p.id));
    }
  }

  Future<void> _edit(MomentPost p) async {
    final l = AppLocalizations.of(context);
    var draft = p.caption;
    final caption = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, update) => AlertDialog(
          title: Text(l.momentsEdit),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.momentsEditHint),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('moment-edit-caption'),
                  initialValue: p.caption,
                  autofocus: true,
                  minLines: 3,
                  maxLines: 7,
                  maxLength: 2000,
                  onChanged: (value) => update(() => draft = value),
                  style: _momentText,
                  decoration: _momentInput(l.momentsCaption),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(l.commonCancel),
            ),
            TextButton(
              onPressed: draft.trim().isEmpty && p.imageUrls.isEmpty
                  ? null
                  : () => Navigator.pop(dialogContext, draft.trim()),
              child: Text(l.momentsSave),
            ),
          ],
        ),
      ),
    );
    if (!mounted || caption == null || caption == p.caption) return;
    setState(() => _busy.add(p.id));
    try {
      final updated = await _repository(context).editCaption(p.id, caption);
      if (mounted) {
        setState(
          () => _posts = [
            for (final post in _posts)
              if (post.id == p.id) updated else post,
          ],
        );
      }
    } catch (_) {
      if (mounted) _error(context);
    } finally {
      if (mounted) setState(() => _busy.remove(p.id));
    }
  }

  Future<void> _compose() async {
    final post = await Navigator.of(context).push<MomentPost>(
      MaterialPageRoute(builder: (_) => const _ComposerScreen()),
    );
    if (mounted && post != null) {
      setState(() {
        _feed = 'explore';
        _posts = [post, ..._posts.where((p) => p.id != post.id)];
      });
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        toolbarHeight: 60,
        title: Text(
          l.momentsTitle,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
      ),
      floatingActionButton: widget.postId != null
          ? null
          : FloatingActionButton(
              tooltip: l.momentsNew,
              onPressed: _compose,
              backgroundColor: AppColors.primary,
              foregroundColor: AppPalette.of(context).textPrimary,
              elevation: 2,
              shape: const CircleBorder(),
              child: const Icon(Icons.add_rounded, size: 28),
            ),
      body: Column(
        children: [
          if (widget.postId == null)
            Container(
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppPalette.of(context).line),
                ),
              ),
              child: Row(
                children: [
                  for (final f in ['explore', 'following'])
                    Expanded(
                      child: Semantics(
                        selected: _feed == f,
                        child: InkWell(
                          onTap: _loading
                              ? null
                              : () {
                                  if (_feed == f) return;
                                  setState(() {
                                    _feed = f;
                                    _posts = [];
                                    _next = null;
                                  });
                                  _load();
                                },
                          child: SizedBox(
                            height: 48,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(
                                  f == 'explore'
                                      ? l.momentsExplore
                                      : l.momentsFollowing,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: _feed == f
                                        ? AppPalette.of(context).textPrimary
                                        : AppPalette.of(context).textSecondary,
                                    fontWeight: _feed == f
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Container(
                                  width: 54,
                                  height: 3,
                                  decoration: BoxDecoration(
                                    color: _feed == f
                                        ? AppColors.primary
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsetsDirectional.fromSTEB(0, 0, 0, 84),
                children: [
                  if (_loading) const LinearProgressIndicator(),
                  if (_failed)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Text(l.momentsError),
                          TextButton(
                            onPressed: _load,
                            child: Text(l.ludoRetry),
                          ),
                        ],
                      ),
                    ),
                  if (!_loading && !_failed && _posts.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 56,
                        horizontal: 24,
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.dynamic_feed_outlined,
                            size: 34,
                            color: AppPalette.of(context).textSecondary,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _feed == 'following'
                                ? l.momentsFollowingEmpty
                                : l.momentsEmpty,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  for (final p in _posts)
                    _MomentFeedItem(
                      post: p,
                      busy: _busy.contains(p.id),
                      onProfile: () => _profile(p.author),
                      friendBusy: _friendBusy.contains(p.author.id),
                      onAddFriend: () => _addFriend(p.author),
                      onAction: (action) => _action(p, action),
                      onComments: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => _CommentsScreen(postId: p.id),
                          ),
                        );
                        if (mounted) await _load();
                      },
                    ),
                  if (_next != null)
                    TextButton(
                      onPressed: _loading ? null : () => _load(more: true),
                      child: Text(l.momentsMore),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MomentFeedItem extends StatelessWidget {
  const _MomentFeedItem({
    required this.post,
    required this.busy,
    required this.onProfile,
    required this.friendBusy,
    required this.onAddFriend,
    required this.onAction,
    required this.onComments,
  });

  final MomentPost post;
  final bool busy;
  final VoidCallback onProfile;
  final bool friendBusy;
  final VoidCallback onAddFriend;
  final ValueChanged<String> onAction;
  final VoidCallback onComments;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppPalette.of(context).divider),
        ),
      ),
      padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 12, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onProfile,
            borderRadius: BorderRadius.circular(24),
            child: AvatarCircle(user: post.author, size: 40),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: onProfile,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              post.author.name,
                              textDirection: directionOf(post.author.name),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppPalette.of(context).textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              MaterialLocalizations.of(context)
                                  .formatMediumDate(post.createdAt.toLocal()),
                              style: TextStyle(
                                color: AppPalette.of(context).textSecondary,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (!post.mine)
                      IconButton(
                        key: ValueKey('moment-friend-${post.author.id}'),
                        tooltip: post.friendshipStatus == 'accepted'
                            ? l.socialAlreadyFriends
                            : post.friendshipStatus == 'pending'
                            ? (post.friendRequestDirection == 'received'
                                  ? l.socialRequestReceived
                                  : l.socialRequested)
                            : l.socialAddFriend,
                        onPressed:
                            friendBusy ||
                                post.friendshipStatus == 'accepted' ||
                                post.friendRequestDirection == 'sent'
                            ? null
                            : post.friendRequestDirection == 'received'
                            ? onProfile
                            : onAddFriend,
                        icon: Icon(
                          post.friendshipStatus == 'accepted'
                              ? Icons.how_to_reg_rounded
                              : post.friendshipStatus == 'pending'
                              ? Icons.schedule_rounded
                              : Icons.person_add_alt_1_rounded,
                          size: 20,
                          color: post.friendshipStatus == 'accepted'
                              ? AppColors.primary
                              : AppPalette.of(context).textSecondary,
                        ),
                      ),
                    PopupMenuButton<String>(
                      tooltip: l.momentsOptions,
                      padding: EdgeInsets.zero,
                      icon: Icon(
                        Icons.more_horiz_rounded,
                        color: AppPalette.of(context).textSecondary,
                        size: 20,
                      ),
                      onSelected: onAction,
                      itemBuilder: (_) => [
                        if (post.mine)
                          PopupMenuItem(
                            value: 'edit',
                            child: Text(l.momentsEdit),
                          ),
                        if (post.mine)
                          PopupMenuItem(
                            value: 'delete',
                            child: Text(l.momentsDelete),
                          ),
                        PopupMenuItem(
                          value: 'report',
                          child: Text(l.momentsReport),
                        ),
                      ],
                    ),
                  ],
                ),
                if (post.caption.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    post.caption,
                    textDirection: directionOf(post.caption),
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: AppPalette.of(context).textPrimary,
                    ),
                  ),
                ],
                if (post.imageUrls.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: post.imageUrls.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: post.imageUrls.length == 1 ? 1 : 2,
                        mainAxisSpacing: 3,
                        crossAxisSpacing: 3,
                        childAspectRatio: post.imageUrls.length == 1
                            ? 1.8
                            : 1.15,
                      ),
                      itemBuilder: (context, index) => InkWell(
                        key: ValueKey('moment-photo-${post.id}-$index'),
                        onTap: () => showDialog<void>(
                          context: context,
                          barrierColor: Colors.black87,
                          builder: (_) => _MomentPhotoLightbox(
                            urls: post.imageUrls,
                            initialIndex: index,
                          ),
                        ),
                        child: BlurredNetworkImage(
                          url: post.imageUrls[index],
                          fit: BoxFit.cover,
                          cacheWidth: 700,
                          error: Center(child: Text(l.momentsPhotoError)),
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    _MomentFeedAction(
                      key: ValueKey('moment-like-${post.id}'),
                      label: post.liked ? l.momentsUnlike : l.momentsLike,
                      icon: post.liked
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      count: post.likes,
                      color: post.liked
                          ? AppColors.danger
                          : AppPalette.of(context).textSecondary,
                      onPressed: busy ? null : () => onAction('like'),
                    ),
                    _MomentFeedAction(
                      key: ValueKey('moment-comments-${post.id}'),
                      label: l.momentsComments,
                      icon: Icons.chat_bubble_outline_rounded,
                      count: post.comments,
                      color: AppPalette.of(context).textSecondary,
                      onPressed: onComments,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MomentPhotoLightbox extends StatefulWidget {
  const _MomentPhotoLightbox({required this.urls, required this.initialIndex});
  final List<String> urls;
  final int initialIndex;

  @override
  State<_MomentPhotoLightbox> createState() => _MomentPhotoLightboxState();
}

class _MomentPhotoLightboxState extends State<_MomentPhotoLightbox> {
  late final PageController _controller;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _controller = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Dialog(
      backgroundColor: AppPalette.of(context).bg,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.72,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 8, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${_index + 1} / ${widget.urls.length}',
                        textDirection: TextDirection.ltr,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      tooltip: l.momentsClosePhoto,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: widget.urls.length,
                  onPageChanged: (index) => setState(() => _index = index),
                  itemBuilder: (context, index) => InteractiveViewer(
                    minScale: 1,
                    maxScale: 4,
                    child: Center(
                      child: BlurredNetworkImage(
                        url: widget.urls[index],
                        fit: BoxFit.contain,
                        error: Text(l.momentsPhotoError),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MomentFeedAction extends StatelessWidget {
  const _MomentFeedAction({
    super.key,
    required this.label,
    required this.icon,
    required this.count,
    required this.color,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final int count;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: TextButton.icon(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: color,
        minimumSize: const Size(48, 40),
        padding: const EdgeInsetsDirectional.fromSTEB(0, 0, 16, 0),
        visualDensity: VisualDensity.compact,
      ),
      icon: Icon(icon, size: 19),
      label: Text('$count', style: const TextStyle(fontSize: 12)),
    ),
  );
}

class _ComposerScreen extends StatefulWidget {
  const _ComposerScreen();
  @override
  State<_ComposerScreen> createState() => _ComposerState();
}

class _ComposerState extends State<_ComposerScreen> {
  final _caption = TextEditingController();
  final _requestId = MomentRepository.requestId();
  final List<MultipartUpload> _photos = [];
  bool _busy = false, _picking = false, _canPop = false;
  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    setState(() => _picking = true);
    try {
      final files = await ImagePicker().pickMultiImage();
      if (files.isEmpty) return;
      if (_photos.length + files.length > 4) {
        throw const FormatException();
      }
      final selected = <MultipartUpload>[];
      for (final file in files) {
        if (await file.length() > 24 * 1024 * 1024 ||
            !RegExp(
              r'\.(jpe?g|png|webp)$',
              caseSensitive: false,
            ).hasMatch(file.name)) {
          throw const FormatException();
        }
        final bytes = await file.readAsBytes();
        final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
        try {
          final descriptor = await ui.ImageDescriptor.encoded(buffer);
          try {
            if (descriptor.width > 6000 || descriptor.height > 6000) {
              throw const FormatException();
            }
          } finally {
            descriptor.dispose();
          }
        } finally {
          buffer.dispose();
        }
        selected.add(MultipartUpload(bytes: bytes, filename: file.name));
      }
      if (mounted) {
        setState(() => _photos.addAll(selected));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).momentsPhotoError),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _publish() async {
    if (_busy || (_caption.text.trim().isEmpty && _photos.isEmpty)) return;
    setState(() => _busy = true);
    try {
      final p = await _repository(context)
          .publish(_caption.text.trim(), _requestId, photos: _photos);
      if (mounted) {
        setState(() => _canPop = true);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) Navigator.pop(context, p);
        });
      }
    } catch (_) {
      if (mounted) _error(context);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _leave() async {
    if (_busy || _picking) return;
    final l = AppLocalizations.of(context);
    final discard =
        (_caption.text.isEmpty && _photos.isEmpty) ||
        await showDialog<bool>(
              context: context,
              builder: (c) => AlertDialog(
                title: Text(l.momentsDiscard),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: Text(l.momentsKeep),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: Text(l.momentsDelete),
                  ),
                ],
              ),
            ) ==
            true;
    if (mounted && discard) {
      setState(() => _canPop = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return PopScope(
      canPop: _canPop,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.momentsNew),
          actions: [
            TextButton(
              onPressed:
                  _busy ||
                      _picking ||
                      (_caption.text.trim().isEmpty && _photos.isEmpty)
                  ? null
                  : _publish,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primaryAlt,
                textStyle: const TextStyle(
                  fontFamily: kFontFamily,
                  fontFamilyFallback: kFontFallback,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: Text(l.momentsPublish),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              l.momentsPublic,
              style: TextStyle(color: AppPalette.of(context).textSecondary),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _caption,
              enabled: !_busy,
              maxLength: 2000,
              minLines: 3,
              maxLines: 8,
              style: _momentText,
              decoration: _momentInput(l.momentsCaption),
              onChanged: (_) => setState(() {}),
            ),
            if (_photos.isNotEmpty) ...[
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _photos.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemBuilder: (context, index) => ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.memory(
                        Uint8List.fromList(_photos[index].bytes),
                        fit: BoxFit.cover,
                        cacheWidth: 600,
                      ),
                      PositionedDirectional(
                        top: 4,
                        end: 4,
                        child: IconButton.filledTonal(
                          tooltip: l.momentsRemovePhoto,
                          onPressed: _busy
                              ? null
                              : () => setState(() => _photos.removeAt(index)),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            TextButton.icon(
              onPressed: _busy || _picking || _photos.length >= 4
                  ? null
                  : _pick,
              icon: const Icon(Icons.image_outlined, size: 20),
              label: Text('${l.momentsAddPhoto} (${_photos.length}/4)'),
            ),
            const SizedBox(height: 12),
            Text(
              l.momentsPhotoHint,
              style: TextStyle(color: AppPalette.of(context).textSecondary),
            ),
            const SizedBox(height: 20),
            if (_busy || _picking) const LinearProgressIndicator(),
          ],
        ),
      ),
    );
  }
}

class _CommentsScreen extends StatefulWidget {
  const _CommentsScreen({required this.postId});
  final int postId;
  @override
  State<_CommentsScreen> createState() => _CommentsState();
}

class _CommentsState extends State<_CommentsScreen> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  MomentComment? _replyTo;
  String _requestId = MomentRepository.requestId();
  List<MomentComment> _items = [];
  int? _next;
  bool _started = false, _loading = false, _sending = false, _failed = false;
  final Set<int> _deleting = {};
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
    }
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _load({bool more = false}) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final page = await _repository(context)
          .comments(widget.postId, before: more ? _next : null);
      if (mounted) {
        setState(() {
          _items = more ? [..._items, ...page.items] : page.items;
          _next = page.next;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _send() async {
    if (_sending || _loading || _text.text.trim().isEmpty) return;
    setState(() => _sending = true);
    try {
      final comment = await _repository(context).comment(
        widget.postId,
        _text.text.trim(),
        _requestId,
        parentId: _replyTo?.id,
      );
      if (mounted) {
        setState(() {
          _items = [comment, ..._items.where((c) => c.id != comment.id)];
          _text.clear();
          _replyTo = null;
          _requestId = MomentRepository.requestId();
        });
      }
    } catch (_) {
      if (mounted) _error(context);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _delete(MomentComment c) async {
    if (!await _confirm(context) || !mounted) return;
    setState(() => _deleting.add(c.id));
    try {
      await _repository(context).deleteComment(widget.postId, c.id);
      if (mounted) setState(() => _items.removeWhere((v) => v.id == c.id));
    } catch (_) {
      if (mounted) _error(context);
    } finally {
      if (mounted) setState(() => _deleting.remove(c.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.momentsComments),
        actions: [
          IconButton(
            tooltip: l.momentsReport,
            icon: const Icon(Icons.flag_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => _ReportScreen(postId: widget.postId),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_loading) const LinearProgressIndicator(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  if (!_sending) await _load();
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    if (_failed)
                      TextButton(
                        onPressed: _load,
                        child: Text('${l.momentsError} ${l.ludoRetry}'),
                      ),
                    if (!_failed && !_loading && _items.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(32),
                        child: Text(l.momentsNoComments),
                      ),
                    for (final c in threadMomentComments(_items))
                      Padding(
                        key: ValueKey('moment-comment-${c.id}'),
                        padding: EdgeInsetsDirectional.only(
                          start: c.isReply ? 32 : 0,
                        ),
                        child: ListTile(
                          tileColor: c.isReply
                              ? AppPalette.of(context).bgElevated
                              : null,
                          leading: InkWell(
                            child: AvatarCircle(
                              user: c.author,
                              size: c.isReply ? 32 : 40,
                            ),
                            onTap: () async {
                              await Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      PublicProfileScreen(userId: c.author.id),
                                ),
                              );
                              if (mounted) await _load();
                            },
                          ),
                          title: Text(
                            c.author.name,
                            textDirection: directionOf(c.author.name),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (c.replyTo != null)
                                Text(
                                  l.momentsReplyTo(c.replyTo!.author.name),
                                  textDirection: directionOf(
                                    c.replyTo!.author.name,
                                  ),
                                  style: TextStyle(
                                    color: AppPalette.of(context).textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              Text(
                                c.body,
                                textDirection: directionOf(c.body),
                                style: TextStyle(
                                  color: AppPalette.of(context).textPrimary,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: l.momentsReply,
                                onPressed: () {
                                  setState(() => _replyTo = c);
                                  _focus.requestFocus();
                                },
                                icon: const Icon(Icons.reply_rounded),
                              ),
                              if (c.mine)
                                IconButton(
                                  tooltip: l.momentsDelete,
                                  onPressed: _deleting.contains(c.id)
                                      ? null
                                      : () => _delete(c),
                                  icon: const Icon(Icons.delete_outline),
                                ),
                            ],
                          ),
                        ),
                      ),
                    if (_next != null)
                      TextButton(
                        onPressed: _loading || _sending
                            ? null
                            : () => _load(more: true),
                        child: Text(l.momentsMore),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_replyTo != null)
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l.momentsReplyTo(_replyTo!.author.name),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          tooltip: l.momentsCancelReply,
                          onPressed: () => setState(() => _replyTo = null),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _text,
                          focusNode: _focus,
                          enabled: !_sending,
                          maxLength: 1000,
                          minLines: 1,
                          maxLines: 4,
                          style: _momentText,
                          decoration: _momentInput(l.momentsCommentHint),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 24),
                        child: IconButton.filled(
                          tooltip: l.momentsSend,
                          onPressed: _sending || _loading ? null : _send,
                          icon: _sending
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(),
                                )
                              : Transform.flip(
                                  flipX:
                                      Directionality.of(context) ==
                                      TextDirection.rtl,
                                  child: const Icon(
                                    Icons.send_rounded,
                                    size: 22,
                                  ),
                                ),
                        ),
                      ),
                    ],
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

class _ReportScreen extends StatefulWidget {
  const _ReportScreen({required this.postId});
  final int postId;
  @override
  State<_ReportScreen> createState() => _ReportState();
}

class _ReportState extends State<_ReportScreen> {
  final _reason = TextEditingController();
  bool _busy = false;
  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy || _reason.text.trim().isEmpty) return;
    setState(() => _busy = true);
    try {
      await _repository(context).report(widget.postId, _reason.text.trim());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).momentsReportSent),
          ),
        );
        Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) _error(context);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.momentsReport)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _reason,
            enabled: !_busy,
            maxLength: 500,
            minLines: 3,
            maxLines: 6,
            style: _momentText,
            decoration: _momentInput(l.momentsReportHint),
          ),
          FilledButton(
            onPressed: _busy ? null : _send,
            child: Text(l.momentsSend),
          ),
        ],
      ),
    );
  }
}
