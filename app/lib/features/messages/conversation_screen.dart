import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/direct_message_repository.dart';
import '../../data/models.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../auth/auth_controller.dart';
import '../profile/public_profile_screen.dart';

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
  Timer? _refreshTimer;
  bool _sending = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_repo != null) return;
    final a = AuthScope.of(context);
    _repo = DirectMessageRepository(a.api, currentUserId: a.publicId);
    unawaited(_load());
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => unawaited(_load()),
    );
  }

  Future<void> _load() async {
    if (_sending) return;
    try {
      final m = await _repo!.messages(widget.conversation.id);
      if (mounted) setState(() => _messages = m);
    } catch (_) {}
  }

  Future<void> _send() async {
    final t = _text.text.trim();
    if (t.isEmpty) return;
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
    _sending = true;
    try {
      final m = await _repo!.send(widget.conversation.id, t);
      if (mounted) {
        setState(() {
          final index = _messages.indexWhere(
            (item) => identical(item, pending),
          );
          if (index < 0) return;
          _messages = [..._messages]..[index] = m;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _messages = _messages
              .where((item) => !identical(item, pending))
              .toList(growable: false),
        );
        _text.text = t;
      }
    } finally {
      _sending = false;
    }
  }

  @override
  void dispose() {
    _text.dispose();
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: InkWell(
        onTap: widget.conversation.userId == null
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
            AvatarCircle(
              user: AppUser(
                id: widget.conversation.userId ?? widget.conversation.id,
                name: widget.conversation.name,
                avatarUrl: widget.conversation.avatarUrl,
              ),
              size: 34,
            ),
            const SizedBox(width: 10),
            Flexible(child: Text(widget.conversation.name)),
          ],
        ),
      ),
    ),
    body: SafeArea(
      child: Column(
        children: [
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
                    color: me ? AppColors.primary : AppColors.surfaceHigh,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(m.text),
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
                  onPressed: _send,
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
