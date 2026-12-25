import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models.dart';
import '../../data/direct_message_repository.dart';
import '../../data/social_repository.dart';
import '../auth/auth_controller.dart';
import 'conversation_screen.dart';
import 'group_editor_screen.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common.dart';
import '../profile/add_friend_screen.dart';
import '../profile/public_profile_screen.dart';
import '../profile/social_hub_screen.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key, this.onUnreadChanged, this.active = true});
  final ValueChanged<int>? onUnreadChanged;
  final bool active;
  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  final _search = TextEditingController();
  List<Conversation> _items = [];
  List<FriendSuggestion> _suggestions = const [];
  final Set<String> _requestedFriends = {};
  final Set<String> _sendingFriendRequests = {};
  int _pendingRequests = 0;
  bool _loaded = false;
  bool _refreshing = false;
  bool _suggestionsLoading = false;
  DateTime? _suggestionsCheckedAt;
  int _suggestionsRequest = 0;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    SocialRepository.friendshipChanges.addListener(_refreshSuggestions);
  }

  @override
  void dispose() {
    SocialRepository.friendshipChanges.removeListener(_refreshSuggestions);
    _refreshTimer?.cancel();
    _search.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    if (widget.active) _startRefreshing();
  }

  @override
  void didUpdateWidget(covariant MessagesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active == widget.active) return;
    if (widget.active) {
      _suggestionsCheckedAt = null;
      _startRefreshing();
    } else {
      _refreshTimer?.cancel();
      _refreshTimer = null;
    }
  }

  void _startRefreshing() {
    unawaited(_load());
    _refreshTimer ??= Timer.periodic(
      const Duration(seconds: 2),
      (_) => unawaited(_load()),
    );
  }

  Future<void> _load() async {
    if (_refreshing) return;
    _refreshing = true;
    final a = AuthScope.of(context);
    try {
      final v = await DirectMessageRepository(
        a.api,
        currentUserId: a.publicId,
      ).conversations();
      if (mounted) {
        setState(() => _items = v);
        widget.onUnreadChanged?.call(v.fold(0, (n, c) => n + c.unread));
        if (v.length < 3) unawaited(_loadSuggestions());
      }
    } catch (_) {}
    try {
      final requests = await SocialRepository(a.api).friendRequests();
      if (mounted) setState(() => _pendingRequests = requests.length);
    } catch (_) {
    } finally {
      _refreshing = false;
    }
  }

  void _refreshSuggestions() {
    if (widget.active && _items.length < 3) {
      unawaited(_loadSuggestions(refresh: true));
    }
  }

  Future<void> _loadSuggestions({bool refresh = false}) async {
    final checkedAt = _suggestionsCheckedAt;
    if (!refresh &&
        (_suggestionsLoading ||
            (checkedAt != null &&
                DateTime.now().difference(checkedAt) <
                    const Duration(seconds: 30)))) {
      return;
    }
    final request = ++_suggestionsRequest;
    _suggestionsLoading = true;
    try {
      final suggestions = await SocialRepository(AuthScope.of(context).api)
          .peopleSuggestions();
      if (mounted && request == _suggestionsRequest) {
        setState(() => _suggestions = suggestions);
      }
    } catch (_) {
      // Keep the last useful suggestions when discovery is unavailable.
    } finally {
      if (mounted && request == _suggestionsRequest) {
        setState(() {
          _suggestionsCheckedAt = DateTime.now();
          _suggestionsLoading = false;
        });
      }
    }
  }

  Future<void> _addSuggestedFriend(AppUser user) async {
    if (_requestedFriends.contains(user.id) ||
        _sendingFriendRequests.contains(user.id)) {
      return;
    }
    setState(() => _sendingFriendRequests.add(user.id));
    try {
      await SocialRepository(AuthScope.of(context).api)
          .sendFriendRequest(user.id);
      if (!mounted) return;
      setState(() => _requestedFriends.add(user.id));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).socialRequestSent)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).socialRequestUnavailable),
        ),
      );
    } finally {
      if (mounted) setState(() => _sendingFriendRequests.remove(user.id));
    }
  }

  Future<void> _openAddFriend() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const AddFriendScreen()),
    );
    if (mounted) await _loadSuggestions(refresh: true);
  }

  Future<void> _openSuggestedProfile(AppUser user) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => PublicProfileScreen(userId: user.id),
      ),
    );
    if (mounted) await _loadSuggestions(refresh: true);
  }

  Widget _discoverySection(AppLocalizations l, {required bool noMessages}) {
    final people = _suggestions.take(6).toList();
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSizes.gutter,
        18,
        AppSizes.gutter,
        28,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (noMessages) ...[
            Text(
              l.messagesDiscoverEmpty,
              style: TextStyle(color: AppPalette.of(context).textSecondary),
            ),
            const SizedBox(height: 20),
          ],
          Row(
            children: [
              Expanded(
                child: Text(
                  l.homeFindFriends,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              TextButton(
                onPressed: _openAddFriend,
                child: Text(l.actionSeeAll),
              ),
            ],
          ),
          if (_suggestionsLoading && people.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (people.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                l.homeOtherPeopleEmpty,
                style: TextStyle(color: AppPalette.of(context).textSecondary),
              ),
            )
          else
            for (final suggestion in people)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Material(
                  color: AppPalette.of(context).surfaceAlt,
                  borderRadius: BorderRadius.circular(16),
                  child: ListTile(
                    key: ValueKey('messages-suggestion-${suggestion.user.id}'),
                    contentPadding: const EdgeInsetsDirectional.fromSTEB(
                      12,
                      4,
                      8,
                      4,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    leading: AvatarCircle(user: suggestion.user, size: 44),
                    title: Text(
                      suggestion.user.name,
                      textDirection: directionOf(suggestion.user.name),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(l.searchUserId(suggestion.user.id)),
                    onTap: () => _openSuggestedProfile(suggestion.user),
                    trailing: TextButton(
                      onPressed:
                          _requestedFriends.contains(suggestion.user.id) ||
                              _sendingFriendRequests.contains(
                                suggestion.user.id,
                              )
                          ? null
                          : () => _addSuggestedFriend(suggestion.user),
                      child: Text(
                        _requestedFriends.contains(suggestion.user.id)
                            ? l.socialRequested
                            : l.socialAddFriend,
                      ),
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Future<void> _openFriends({bool requests = false}) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SocialHubScreen(initialTab: requests ? 3 : 0),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _newChat() async {
    final a = AuthScope.of(context);
    final repo = DirectMessageRepository(a.api, currentUserId: a.publicId);
    final controller = TextEditingController();
    List<AppUser> users = [];
    try {
      users = await SocialRepository(a.api).friends();
    } catch (_) {}
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: Text(AppLocalizations.of(context).messagesNewChat),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: controller,
                  decoration: InputDecoration(
                    hintText: AppLocalizations.of(context).actionSearch,
                  ),
                  onChanged: (q) async {
                    if (q.trim().isEmpty) {
                      final r = await SocialRepository(a.api).friends();
                      if (context.mounted) setDialog(() => users = r);
                      return;
                    }
                    if (q.trim().length < 2) return;
                    final r = await repo.search(q.trim());
                    if (context.mounted) setDialog(() => users = r);
                  },
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    AppLocalizations.of(context).socialFriends,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                ...users.map(
                  (u) => ListTile(
                    leading: AvatarCircle(user: u, size: 36),
                    title: Text(u.name),
                    subtitle: Text(u.id),
                    onTap: () async {
                      final c = await repo.start(u.id);
                      if (!dialogContext.mounted) return;
                      Navigator.pop(dialogContext);
                      if (!mounted) return;
                      await Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => ConversationScreen(conversation: c),
                        ),
                      );
                      await _load();
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final query = _search.text.trim().toLowerCase();
    final conversations = query.isEmpty
        ? _items
        : _items
              .where(
                (item) =>
                    item.name.toLowerCase().contains(query) ||
                    item.preview.toLowerCase().contains(query),
              )
              .toList();
    final showRequests = query.isEmpty;
    final showSuggestions = query.isEmpty && _items.length < 3;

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
                  child: Text(
                    l.messagesTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  tooltip: l.socialFriends,
                  onPressed: _openFriends,
                  icon: const Icon(Icons.people_alt_outlined, size: 24),
                ),
                IconButton(
                  key: const ValueKey('messages-new-group'),
                  tooltip: l.groupNew,
                  icon: const Icon(Icons.group_add_outlined),
                  onPressed: () async {
                    final conversation = await Navigator.push<Conversation>(
                      context,
                      MaterialPageRoute<Conversation>(
                        builder: (_) => const GroupEditorScreen(),
                      ),
                    );
                    if (!context.mounted || conversation == null) return;
                    await Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            ConversationScreen(conversation: conversation),
                      ),
                    );
                    if (mounted) await _load();
                  },
                ),
                Tooltip(
                  message: l.messagesNewChat,
                  child: FilledButton.icon(
                    key: const ValueKey('messages-compose'),
                    onPressed: _newChat,
                    icon: const Icon(Icons.edit_square, size: 18),
                    label: Text(
                      l.messagesNewChat,
                      style: const TextStyle(fontSize: 11),
                    ),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      minimumSize: const Size(48, 36),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.gutter),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: l.messagesSearchHint,
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: AppPalette.of(context).textTertiary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.only(bottom: 24),
              itemCount:
                  conversations.length +
                  (showRequests ? 1 : 0) +
                  (showSuggestions || conversations.isEmpty ? 1 : 0),
              itemBuilder: (context, i) {
                if (showRequests && i == 0) {
                  return ListTile(
                    key: const ValueKey('messages-friend-requests'),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.gutter,
                      vertical: 4,
                    ),
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.accent,
                      child: Icon(
                        Icons.person_add_rounded,
                        color: Colors.white,
                      ),
                    ),
                    title: Text(
                      _pendingRequests == 0
                          ? l.socialRequests
                          : '${l.socialRequests} ($_pendingRequests)',
                    ),
                    trailing: Icon(
                      Directionality.of(context) == TextDirection.rtl
                          ? Icons.chevron_left_rounded
                          : Icons.chevron_right_rounded,
                    ),
                    onTap: () => _openFriends(requests: true),
                  );
                }
                final index = i - (showRequests ? 1 : 0);
                if (index >= conversations.length) {
                  if (showSuggestions) {
                    return _discoverySection(
                      l,
                      noMessages: conversations.isEmpty,
                    );
                  }
                  return Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      query.isEmpty ? l.messagesEmpty : l.messagesSearchEmpty,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppPalette.of(context).textSecondary,
                      ),
                    ),
                  );
                }
                return _ConversationRow(
                  conversation: conversations[index],
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ConversationScreen(
                          conversation: conversations[index],
                        ),
                      ),
                    );
                    await _load();
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ConversationRow extends StatelessWidget {
  const _ConversationRow({required this.conversation, required this.onTap});

  final Conversation conversation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = conversation;
    final user = AppUser(
      id: c.userId ?? c.id,
      name: c.name,
      avatarUrl: c.avatarUrl,
      avatarFrame: c.avatarFrame,
    );

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.gutter,
          vertical: 10,
        ),
        child: Row(
          children: [
            if (c.isGroup)
              const CircleAvatar(radius: 24, child: Icon(Icons.groups_rounded))
            else
              AvatarCircle(user: user, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          c.name,
                          textDirection: directionOf(c.name),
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
                      ),
                      if (c.verified) ...[
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.verified_rounded,
                          size: 14,
                          color: AppColors.accent,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      if (c.isVoiceNote) ...[
                        Icon(
                          Icons.mic_rounded,
                          size: 13,
                          color: AppPalette.of(context).textSecondary,
                        ),
                        const SizedBox(width: 3),
                      ],
                      Expanded(
                        child: Text(
                          // A voice note has no text to show, so the label is
                          // app chrome and gets translated. Real message text
                          // is user content and is shown as-is.
                          c.isVoiceNote
                              ? AppLocalizations.of(context).messagesVoiceNote
                              : c.preview,
                          // The label follows the UI language; a real preview
                          // follows whatever language it was written in.
                          textDirection: c.isVoiceNote
                              ? null
                              : directionOf(c.preview),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: kFontFamily,
                            fontFamilyFallback: kFontFallback,
                            fontSize: 13,
                            color: AppPalette.of(context).textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  c.time,
                  style: TextStyle(
                    fontFamily: kFontFamily,
                    fontFamilyFallback: kFontFallback,
                    fontSize: 11,
                    color: AppPalette.of(context).textTertiary,
                  ),
                ),
                const SizedBox(height: 6),
                if (c.unread > 0)
                  UnreadBadge(count: c.unread, color: AppColors.accent)
                else if (c.dot)
                  Container(
                    width: 9,
                    height: 9,
                    decoration: const BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                    ),
                  )
                else
                  const SizedBox(height: 9),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
