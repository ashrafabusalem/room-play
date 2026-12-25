import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/board_game_connection.dart';
import '../../data/models.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../auth/auth_controller.dart';
import 'pool_screen.dart';
import 'game_invite_button.dart';

class RoomPoolScreen extends StatefulWidget {
  const RoomPoolScreen({
    super.key,
    required this.room,
    this.spectatorOnly = false,
  });
  final Room room;
  final bool spectatorOnly;
  @override
  State<RoomPoolScreen> createState() => _RoomPoolScreenState();
}

class _RoomPoolScreenState extends State<RoomPoolScreen> {
  BoardGameConnection? _connection;
  int? _selectedPlayerCount;
  bool _changingMode = false;

  Future<void> _create(int playerCount) async {
    final c = _connection!;
    if (c.status == 'lobby') {
      final l = AppLocalizations.of(context);
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l.poolChangeFormat),
          content: Text(l.poolChangeFormatConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l.boardGameCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l.boardGameConfirm),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      setState(() => _changingMode = true);
      try {
        if (!await c.act('finish')) return;
        await c.act('create', body: {'player_count': playerCount});
      } finally {
        if (mounted) setState(() => _changingMode = false);
      }
      return;
    }
    await c.act('create', body: {'player_count': playerCount});
  }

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
    final host = widget.room.members.any(
      (u) => u.isMe && (u.isHost || u.isModerator),
    );
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) {
        final lobbyPlayerCount = c.status == 'lobby'
            ? (c.state['lobby_player_count'] as num?)?.toInt() ?? 4
            : 2;
        final selectedPlayerCount = _selectedPlayerCount ?? lobbyPlayerCount;
        if (!_changingMode &&
            (c.status == 'active' || c.status == 'finished')) {
          return PoolScreen(connection: c, spectatorOnly: widget.spectatorOnly);
        }
        return Scaffold(
          appBar: AppBar(
            title: Text(l.poolTitle),
            actions: widget.spectatorOnly
                ? null
                : [GameInviteButton(roomId: widget.room.id, game: 'pool')],
          ),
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
                  for (var index = 0; index < c.players.length; index++)
                    ListTile(
                      leading: AvatarCircle(user: c.players[index], size: 40),
                      title: Text(c.players[index].name),
                      trailing: lobbyPlayerCount == 4
                          ? Text(l.poolTeam(index.isEven ? 1 : 2))
                          : null,
                    ),
                  const SizedBox(height: 12),
                  Text(
                    (c.session == null
                                ? selectedPlayerCount
                                : lobbyPlayerCount) ==
                            4
                        ? l.poolRoomLobbyHint
                        : l.poolRoomSinglesHint,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  if (host &&
                      !widget.spectatorOnly &&
                      (c.session == null || c.status == 'lobby')) ...[
                    Text(l.poolChooseFormat),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      alignment: WrapAlignment.center,
                      children: [
                        ChoiceChip(
                          label: Text(l.poolSinglesMatch),
                          selected: selectedPlayerCount == 2,
                          onSelected: c.busy
                              ? null
                              : (_) => setState(() => _selectedPlayerCount = 2),
                        ),
                        ChoiceChip(
                          label: Text(l.poolDoublesMatch),
                          selected: selectedPlayerCount == 4,
                          onSelected: c.busy
                              ? null
                              : (_) => setState(() => _selectedPlayerCount = 4),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (c.session == null && host && !widget.spectatorOnly)
                    FilledButton(
                      onPressed: c.busy
                          ? null
                          : () => _create(selectedPlayerCount),
                      child: Text(l.boardGameCreate),
                    ),
                  if (c.status == 'lobby' &&
                      c.isHost &&
                      !widget.spectatorOnly &&
                      selectedPlayerCount != lobbyPlayerCount)
                    FilledButton(
                      onPressed: c.busy
                          ? null
                          : () => _create(selectedPlayerCount),
                      child: Text(l.poolChangeFormat),
                    ),
                  if (c.session == null && !host) Text(l.boardGameWaitHost),
                  if (!widget.spectatorOnly &&
                      c.status == 'lobby' &&
                      c.myIndex == null &&
                      c.players.length < lobbyPlayerCount)
                    FilledButton(
                      onPressed: c.busy ? null : () => c.act('join'),
                      child: Text(l.boardGameJoin),
                    ),
                  if (!widget.spectatorOnly && c.isHost && c.status == 'lobby')
                    FilledButton(
                      onPressed: c.busy || c.players.length != lobbyPlayerCount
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
