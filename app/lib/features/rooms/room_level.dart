import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../data/models.dart';
import '../../l10n/gen/app_localizations.dart';

class RoomLevelPill extends StatelessWidget {
  const RoomLevelPill({super.key, required this.level, required this.onTap});

  final RoomLevel level;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    key: const ValueKey('room-level'),
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF17804A), Color(0xFF2FB56B)],
        ),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.eco_rounded, size: 12, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            AppLocalizations.of(context).homeFriendLevel(level.number),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    ),
  );
}

Future<void> showRoomLevelSheet(BuildContext context, RoomLevel level) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final l = AppLocalizations.of(context);
        final next = level.next;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l.roomLevelTitle(level.number),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: level.progress,
                    minHeight: 10,
                    color: AppColors.success,
                    backgroundColor: Colors.white12,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  next == null
                      ? l.roomLevelMax
                      : l.roomLevelProgress(
                          next - level.gold,
                          level.number + 1,
                        ),
                ),
                const SizedBox(height: 6),
                Text(
                  l.roomLevelHelp,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppPalette.of(context).textSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
