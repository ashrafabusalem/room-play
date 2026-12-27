import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../l10n/gen/app_localizations.dart';

/// The room's single bottom bar. The audience gets the essentials; taking a
/// seat adds the microphone and reactions. While someone is typing the
/// message field takes the whole width.
class RoomBottomBar extends StatelessWidget {
  const RoomBottomBar({
    super.key,
    required this.seated,
    required this.typing,
    required this.controller,
    required this.focusNode,
    required this.onSend,
    required this.micOn,
    required this.micLocked,
    required this.onToggleMic,
    required this.onReaction,
    required this.onMessages,
    required this.onGift,
    required this.onTools,
  });

  final bool seated;
  final bool typing;
  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onSend;
  final bool micOn;
  final bool micLocked;
  final VoidCallback onToggleMic;
  final VoidCallback onReaction;
  final VoidCallback onMessages;
  final VoidCallback onGift;
  final VoidCallback onTools;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
      child: Row(
        children: [
          if (seated && !typing) ...[
            _BarButton(
              key: const ValueKey('room-mic-toggle'),
              icon: micLocked
                  ? Icons.lock_rounded
                  : micOn
                  ? Icons.mic_rounded
                  : Icons.mic_off_rounded,
              label: micLocked ? l.roomMicrophoneLocked : l.roomControlMic,
              background: micOn && !micLocked ? AppColors.micActive : null,
              color: micOn && !micLocked ? Colors.white : AppColors.danger,
              onTap: onToggleMic,
            ),
            _BarButton(
              key: const ValueKey('room-reaction-button'),
              icon: Icons.emoji_emotions_outlined,
              label: l.roomSeatReaction,
              onTap: onReaction,
            ),
          ],
          // Keyed so the field keeps its focus as buttons come and go.
          Expanded(
            key: const ValueKey('room-composer-slot'),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: _composer(l),
            ),
          ),
          if (!typing) ...[
            _BarButton(
              key: const ValueKey('room-tools-button'),
              icon: Icons.menu_rounded,
              label: l.roomToolsTitle,
              onTap: onTools,
            ),
            _BarButton(
              key: const ValueKey('room-open-gifts'),
              icon: Icons.card_giftcard_rounded,
              label: l.giftSendTitle,
              color: AppColors.levelPink,
              onTap: onGift,
            ),
            _BarButton(
              key: const ValueKey('room-messages-button'),
              icon: Icons.chat_bubble_outline_rounded,
              label: l.messagesTitle,
              onTap: onMessages,
            ),
          ],
        ],
      ),
    );
  }

  Widget _composer(AppLocalizations l) => ListenableBuilder(
    listenable: Listenable.merge([controller, focusNode]),
    builder: (context, _) {
      final writing = focusNode.hasFocus || controller.text.isNotEmpty;
      const border = OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(999)),
        borderSide: BorderSide.none,
      );
      return TextField(
        key: const ValueKey('room-chat-composer'),
        controller: controller,
        focusNode: focusNode,
        textInputAction: TextInputAction.send,
        onSubmitted: (_) => onSend(),
        style: const TextStyle(fontSize: 14, color: Colors.white),
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: Colors.white.withValues(alpha: .14),
          border: border,
          enabledBorder: border,
          focusedBorder: border,
          hintText: l.roomChatHint,
          hintMaxLines: 1,
          hintStyle: TextStyle(
            fontSize: 13,
            color: Colors.white.withValues(alpha: .7),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 11,
          ),
          suffixIconConstraints: const BoxConstraints.tightFor(
            width: 42,
            height: 40,
          ),
          suffixIcon: writing
              ? IconButton(
                  tooltip: l.momentsSend,
                  padding: EdgeInsets.zero,
                  icon: const Icon(
                    Icons.send_rounded,
                    size: 18,
                    color: AppColors.accent,
                  ),
                  onPressed: onSend,
                )
              : null,
        ),
      );
    },
  );
}

class _BarButton extends StatelessWidget {
  const _BarButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = Colors.white,
    this.background,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;
  final Color? background;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onTap,
    padding: EdgeInsets.zero,
    constraints: const BoxConstraints.tightFor(width: 38, height: 40),
    style: IconButton.styleFrom(
      backgroundColor: background,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    icon: Icon(icon, size: 23, color: color),
  );
}

/// Everything that does not earn a permanent place in the bottom bar.
class RoomToolsSheet extends StatelessWidget {
  const RoomToolsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tools = [
      (
        'game',
        Icons.sports_esports_rounded,
        l.roomControlGame,
        AppColors.accent,
      ),
      ('music', Icons.music_note_rounded, l.roomMusicShort, AppColors.primary),
      (
        'effects',
        Icons.auto_awesome_rounded,
        l.roomCelebrationsTitle,
        AppColors.levelPink,
      ),
      (
        'effect-settings',
        Icons.animation_rounded,
        l.roomEffectSettings,
        AppColors.success,
      ),
      ('more', Icons.tune_rounded, l.roomControlMore, AppColors.warning),
    ];
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (id, icon, label, color) in tools)
              Expanded(
                child: InkWell(
                  key: ValueKey('room-$id-button'),
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => Navigator.pop(context, id),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: .2),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(icon, color: color, size: 26),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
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
