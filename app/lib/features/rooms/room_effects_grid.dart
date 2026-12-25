import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';

class RoomEffectsGrid extends StatelessWidget {
  const RoomEffectsGrid({super.key, required this.onSelected});
  final Future<void> Function(String) onSelected;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final effects = [
      ('confetti', '🎉', l.roomEffectConfetti),
      ('hearts', '💖', l.roomEffectHearts),
      ('stars', '✨', l.roomEffectStars),
      ('fireworks', '🎆', l.roomEffectFireworks),
      ('aurora', '🌌', l.roomEffectAurora),
      ('bubbles', '🫧', l.roomEffectBubbles),
      ('comets', '☄️', l.roomEffectComets),
      ('spotlight', '🔦', l.roomEffectSpotlight),
      ('petals', '🌸', l.roomEffectPetals),
    ];
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        for (final e in effects)
          InkWell(
            key: ValueKey('room-effect-${e.$1}'),
            borderRadius: BorderRadius.circular(16),
            onTap: () => onSelected(e.$1),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(e.$2, style: const TextStyle(fontSize: 32)),
                const SizedBox(height: 6),
                Text(e.$3, textAlign: TextAlign.center),
              ],
            ),
          ),
      ],
    );
  }
}
