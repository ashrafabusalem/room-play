import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';

class SeatReactionOverlay extends StatefulWidget {
  const SeatReactionOverlay({super.key, required this.child, this.reaction});
  final Widget child;
  final Map<String, dynamic>? reaction;
  @override
  State<SeatReactionOverlay> createState() => _SeatReactionOverlayState();
}

class _SeatReactionOverlayState extends State<SeatReactionOverlay> {
  Timer? timer;
  bool visible = false;
  @override
  void initState() {
    super.initState();
    refresh();
  }

  void refresh() {
    timer?.cancel();
    visible = widget.reaction != null;
    if (visible) {
      timer = Timer(const Duration(seconds: 5), () {
        if (mounted) setState(() => visible = false);
      });
    }
  }

  @override
  void didUpdateWidget(covariant SeatReactionOverlay old) {
    super.didUpdateWidget(old);
    if (old.reaction?['id'] != widget.reaction?['id']) refresh();
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    clipBehavior: Clip.none,
    children: [
      widget.child,
      if (visible)
        Positioned.fill(
          child: IgnorePointer(
            child: Center(
              child: TweenAnimationBuilder<double>(
                key: ValueKey(widget.reaction?['id']),
                tween: Tween(begin: .3, end: 1),
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutBack,
                builder: (context, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: Text(
                  widget.reaction?['emoji'] as String? ?? '',
                  style: const TextStyle(fontSize: 32),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

class SeatReactionPicker extends StatelessWidget {
  const SeatReactionPicker({super.key, required this.onSelected});
  final ValueChanged<String> onSelected;
  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  AppLocalizations.of(context).roomSeatReaction,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              const CloseButton(),
            ],
          ),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final emoji in [
                '😂',
                '❤️',
                '👏',
                '🔥',
                '😎',
                '😭',
                '😮',
                '👍',
              ])
                InkWell(
                  key: ValueKey('seat-reaction-$emoji'),
                  onTap: () => onSelected(emoji),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Text(emoji, style: const TextStyle(fontSize: 30)),
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}
