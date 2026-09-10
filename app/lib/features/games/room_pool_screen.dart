import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/board_game_connection.dart';
import '../../data/models.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../auth/auth_controller.dart';
import 'pool_screen.dart';

class RoomPoolScreen extends StatefulWidget {
  const RoomPoolScreen({super.key, required this.room});
  final Room room;
  @override
  State<RoomPoolScreen> createState() => _RoomPoolScreenState();
}

class _RoomPoolScreenState extends State<RoomPoolScreen> {
  BoardGameConnection? _connection;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _connection ??= BoardGameConnection(
      AuthScope.of(context).api,
      widget.room.id,
      'pool',
    )..startPolling();
  }

  @override
  void dispose() {
    _connection?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _connection!, l = AppLocalizations.of(context);
    final host = widget.room.members.any((u) => u.isMe && u.isHost);
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) {
        if (c.status == 'active' || c.status == 'finished') {
          return PoolScreen(connection: c);
        }
        return Scaffold(
          appBar: AppBar(title: Text(l.poolTitle)),
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('🎱', style: TextStyle(fontSize: 70)),
                  const SizedBox(height: 12),
                  Text(
                    widget.room.name,
                    style: Theme.of(context).textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    l.boardGameLobby,
                    style: const TextStyle(color: AppColors.gold),
                  ),
                  const SizedBox(height: 20),
                  if (c.loading)
                    const CircularProgressIndicator()
                  else if (c.failed) ...[
                    Text(l.errorNetwork),
                    TextButton(
                      onPressed: c.refresh,
                      child: Text(l.boardGameRetry),
                    ),
                  ],
                  for (final user in c.players)
                    ListTile(
                      leading: AvatarCircle(user: user, size: 40),
                      title: Text(user.name),
                    ),
                  const SizedBox(height: 12),
                  Text(l.poolRoomLobbyHint, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  if (c.session == null && host)
                    FilledButton(
                      onPressed: c.busy ? null : () => c.act('create'),
                      child: Text(l.boardGameCreate),
                    ),
                  if (c.session == null && !host) Text(l.boardGameWaitHost),
                  if (c.status == 'lobby' &&
                      c.myIndex == null &&
                      c.players.length < 2)
                    FilledButton(
                      onPressed: c.busy ? null : () => c.act('join'),
                      child: Text(l.boardGameJoin),
                    ),
                  if (c.isHost && c.status == 'lobby')
                    FilledButton(
                      onPressed: c.busy || c.players.length != 2
                          ? null
                          : () => c.act('start'),
                      child: Text(l.boardGameStart),
                    ),
                  if (c.myIndex != null) Text(l.boardGameJoined),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
