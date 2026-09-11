import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'color_clash_screen.dart';

/// Vector-built illustrations stay crisp on every display density.
class GameArtwork extends StatelessWidget {
  const GameArtwork({super.key, required this.game});
  final String game;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: 84,
      height: 84,
      decoration: BoxDecoration(
        color: AppColors.bgElevated,
        borderRadius: BorderRadius.circular(20),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: switch (game) {
          'pool' => Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: Container(
                  margin: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: AppColors.micActive,
                    border: Border.all(
                      color: AppColors.gold.withValues(alpha: .6),
                      width: 3,
                    ),
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
              ),
              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.bg,
                ),
                child: Center(
                  child: Container(
                    width: 25,
                    height: 25,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.textPrimary,
                    ),
                    child: const Center(
                      child: Text(
                        '8',
                        style: TextStyle(
                          color: AppColors.bg,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          'ludo' => Stack(
            alignment: Alignment.center,
            children: [
              for (var i = 0; i < 4; i++)
                Positioned(
                  left: i % 2 * 36.0 + 8,
                  top: i ~/ 2 * 36.0 + 8,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: [
                        AppColors.danger,
                        AppColors.success,
                        AppColors.gold,
                        AppColors.accent,
                      ][i],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.circle,
                      size: 15,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              const Icon(Icons.casino, size: 30, color: AppColors.textPrimary),
            ],
          ),
          'cards' => Stack(
            alignment: Alignment.center,
            children: [
              for (var i = 0; i < 3; i++)
                Transform.translate(
                  offset: Offset((i - 1) * 13.0, 0),
                  child: Transform.rotate(
                    angle: (i - 1) * .23,
                    child: ClashCard(
                      color: ['blue', 'yellow', 'red'][i],
                      value: '${i + 2}',
                      width: 40,
                      height: 58,
                    ),
                  ),
                ),
            ],
          ),
          'spy' => const Icon(
            Icons.visibility_off_rounded,
            size: 52,
            color: AppColors.accent,
          ),
          _ => Stack(
            alignment: Alignment.center,
            children: [
              Transform.translate(
                offset: const Offset(-12, -8),
                child: const Icon(
                  Icons.chat_bubble,
                  size: 46,
                  color: AppColors.primary,
                ),
              ),
              Transform.translate(
                offset: const Offset(13, 12),
                child: const Icon(Icons.bolt, size: 42, color: AppColors.gold),
              ),
            ],
          ),
        },
      ),
    ),
  );
}
