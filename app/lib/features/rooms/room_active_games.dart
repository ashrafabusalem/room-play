import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../data/room_active_games_repository.dart';
import '../../l10n/gen/app_localizations.dart';

class RoomActiveGames extends StatelessWidget {
  const RoomActiveGames({
    super.key,
    required this.games,
    required this.onJoin,
    required this.onOpen,
    this.busyGame,
  });

  final List<RoomActiveGame> games;
  final String? busyGame;
  final ValueChanged<RoomActiveGame> onJoin;
  final ValueChanged<RoomActiveGame> onOpen;

  @override
  Widget build(BuildContext context) {
    if (games.isEmpty) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    return SizedBox(
      height: 75,
      child: ListView.separated(
        key: const ValueKey('room-active-games'),
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 12),
        scrollDirection: Axis.horizontal,
        itemCount: games.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final game = games[index];
          final title = switch (game.game) {
            'pool' => l.poolTitle,
            'ludo' => l.ludoTitle,
            'cards' => l.cardsTitle,
            'spy' => l.spyTitle,
            _ => l.truthDareTitle,
          };
          final icon = switch (game.game) {
            'pool' => '🎱',
            'ludo' => '🎲',
            'cards' => '🃏',
            'spy' => '🕵️',
            _ => '🎭',
          };
          final action = game.isPlayer
              ? l.roomGameContinue
              : game.canJoin
              ? l.roomGameJoin
              : l.roomGameWatch;
          return Container(
            constraints: const BoxConstraints(minWidth: 228, maxWidth: 270),
            padding: const EdgeInsetsDirectional.fromSTEB(10, 8, 8, 8),
            decoration: BoxDecoration(
              color: AppPalette.of(context).surfaceHigh.withValues(alpha: .92),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppPalette.of(context).line),
            ),
            child: Row(
              children: [
                Text(icon, style: const TextStyle(fontSize: 27)),
                const SizedBox(width: 7),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppPalette.of(context).textPrimary,
                        ),
                      ),
                      Text(
                        game.status == 'active'
                            ? l.roomGamePlaying(game.playerCount)
                            : l.roomGameLobby(
                                game.playerCount,
                                game.capacity ?? 4,
                              ),
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 11,
                          color: AppPalette.of(context).textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 5),
                TextButton(
                  key: ValueKey('room-game-${game.game}-action'),
                  onPressed: busyGame == game.game
                      ? null
                      : () => game.canJoin ? onJoin(game) : onOpen(game),
                  style: TextButton.styleFrom(
                    foregroundColor: AppPalette.of(context).textPrimary,
                    backgroundColor: game.canJoin
                        ? AppColors.primary
                        : AppColors.micActive,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: const Size(0, 32),
                  ),
                  child: Text(action),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
