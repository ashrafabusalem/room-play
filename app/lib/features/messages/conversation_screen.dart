import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../data/direct_message_repository.dart';
import '../../data/direct_message_realtime.dart';
import '../../data/chat_message_merge.dart';
import '../../data/group_chat_repository.dart';
import '../../data/models.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../auth/auth_controller.dart';
import '../profile/public_profile_screen.dart';
import 'group_details_screen.dart';

class ConversationScreen extends StatefulWidget {
  const ConversationScreen({super.key, required this.conversation});
  final Conversation conversation;
  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  final _text = TextEditingController();
  List<ChatMessage> _messages = [];
  DirectMessageRepository? _repo;
  DirectMessageRealtime? _realtime;
  Timer? _refreshTimer;
  bool _loading = false;
  bool _loadError = false;
  bool _sending = false;
  final _retryIds = <String, String>{};
  String? _groupName;

  Future<void> _groupDetails() async {
    final left = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => GroupDetailsScreen(id: widget.conversation.id),
      ),
    );
    if (!mounted) return;
    if (left == true) {
      Navigator.pop(context);
      return;
    }
    try {
      final details = await GroupChatRepository(AuthScope.of(context).api)
          .details(widget.conversation.id);
      if (mounted) setState(() => _groupName = details.conversation.name);
    } catch (_) {
      /* The normal refresh shows an access error if removed. */
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_repo != null) return;
    final a = AuthScope.of(context);
    _repo = DirectMessageRepository(a.api, currentUserId: a.publicId);
    unawaited(_load());
    if (a.token != null && a.publicId != null) {
      _realtime = DirectMessageRealtime(
        token: a.token!,
        currentUserId: a.publicId!,
      );
      unawaited(_connectRealtime());
    }
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => unawaited(_load()),
    );
  }

  Future<void> _connectRealtime() async {
    try {
      await _realtime!.listen(widget.conversation.id, (message) {
        if (!mounted ||
            (message.id.isNotEmpty &&
                _messages.any((current) => current.id == message.id))) {
          return;
        }
        setState(() => _messages = [..._messages, message]);
      }, isGroup: widget.conversation.isGroup);
    } catch (_) {
      // Polling remains available when Reverb is disconnected.
    }
  }

  Future<void> _load() async {
    if (_loading || !mounted) return;
    _loading = true;
    try {
      final m = await _repo!.messages(
        widget.conversation.id,
        isGroup: widget.conversation.isGroup,
      );
      if (mounted) {
        setState(() {
          _messages = mergeChatMessages(m, _messages);
          _loadError = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadError = true);
    } finally {
      _loading = false;
    }
  }

  Future<void> _send() async {
    final t = _text.text.trim();
    if (t.isEmpty || _sending) return;
    setState(() => _sending = true);
    _text.clear();
    final auth = AuthScope.of(context);
    final pending = ChatMessage(
      sender: AppUser(
        id: auth.publicId ?? '',
        name: auth.name ?? '',
        level: auth.level,
        isMe: true,
      ),
      text: t,
    );
    setState(() => _messages = [..._messages, pending]);
    try {
      final m = await _repo!.send(
        widget.conversation.id,
        t,
        isGroup: widget.conversation.isGroup,
        requestId: widget.conversation.isGroup
            ? _retryIds.putIfAbsent(t, groupMessageRequestId)
            : null,
      );
      _retryIds.remove(t);
      if (mounted) {
        setState(() {
          _messages = confirmChatMessage(_messages, pending, m);
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _messages = _messages
              .where((item) => !identical(item, pending))
              .toList(growable: false),
        );
        _text.text = _text.text.isEmpty ? t : '$t\n${_text.text}';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).groupSendError)),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    unawaited(_realtime?.dispose());
    _text.dispose();
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: InkWell(
        onTap: widget.conversation.isGroup
            ? _groupDetails
            : widget.conversation.userId == null
            ? null
            : () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      PublicProfileScreen(userId: widget.conversation.userId!),
                ),
              ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.conversation.isGroup)
              const CircleAvatar(
                radius: 17,
                child: Icon(Icons.groups_rounded, size: 22),
              )
            else
              AvatarCircle(
                user: AppUser(
                  id: widget.conversation.userId ?? widget.conversation.id,
                  name: widget.conversation.name,
                  avatarUrl: widget.conversation.avatarUrl,
                  avatarFrame: widget.conversation.avatarFrame,
                ),
                size: 34,
              ),
            const SizedBox(width: 10),
            Flexible(child: Text(_groupName ?? widget.conversation.name)),
          ],
        ),
      ),
    ),
    body: SafeArea(
      child: Column(
        children: [
          if (_loadError)
            MaterialBanner(
              content: Text(AppLocalizations.of(context).errorNetwork),
              actions: [
                TextButton(
                  onPressed: _load,
                  child: Text(AppLocalizations.of(context).engagementRetry),
                ),
              ],
            ),
          Expanded(
            child: ListView.builder(
              reverse: true,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (c, i) {
                final m = _messages[_messages.length - 1 - i];
                final me = m.sender?.isMe ?? false;
                final bubble = Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: me
                        ? AppColors.primary
                        : AppPalette.of(context).surfaceHigh,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.conversation.isGroup && !me)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Text(
                            m.sender?.name ?? '',
                            style: const TextStyle(
                              color: AppColors.accent,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      Text(
                        m.text,
                        style: TextStyle(
                          color: me
                              ? Colors.white
                              : AppPalette.of(context).textPrimary,
                        ),
                      ),
                    ],
                  ),
                );
                return Align(
                  alignment: me
                      ? AlignmentDirectional.centerEnd
                      : AlignmentDirectional.centerStart,
                  child: me
                      ? bubble
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            AvatarCircle(
                              user:
                                  m.sender ??
                                  AppUser(
                                    id: widget.conversation.userId ?? '',
                                    name: widget.conversation.name,
                                    avatarUrl: widget.conversation.avatarUrl,
                                  ),
                              size: 30,
                            ),
                            const SizedBox(width: 8),
                            Flexible(child: bubble),
                          ],
                        ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _text,
                    onSubmitted: (_) => _send(),
                    decoration: InputDecoration(
                      hintText: AppLocalizations.of(context).roomChatHint,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _sending ? null : _send,
                  icon: const Icon(
                    Icons.send_rounded,
                    color: AppColors.primary,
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
