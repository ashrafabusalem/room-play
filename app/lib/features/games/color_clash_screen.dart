import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../data/board_game_connection.dart';
import '../../data/models.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../../widgets/common.dart';
import '../auth/auth_controller.dart';
import 'game_invite_button.dart';
import 'game_reward_notice.dart';

class ColorClashScreen extends StatefulWidget {
  const ColorClashScreen({
    super.key,
    required this.room,
    this.connection,
    this.spectatorOnly = false,
  });
  final Room room;
  final BoardGameConnection? connection;
  final bool spectatorOnly;
  @override
  State<ColorClashScreen> createState() => _ColorClashScreenState();
}

class _ColorClashScreenState extends State<ColorClashScreen> {
  BoardGameConnection? _connection;
  bool _declare = false;
  BoardGameConnection get c => _connection!;
  bool get _turn =>
      !widget.spectatorOnly &&
      c.status == 'active' &&
      c.myIndex != null &&
      c.myIndex == c.state['turn'] &&
      !c.busy &&
      !c.failed;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _connection ??=
        widget.connection ??
        (BoardGameConnection(AuthScope.of(context).api, widget.room.id, 'cards')
          ..startPolling());
  }

  @override
  void dispose() {
    if (widget.connection == null) _connection?.dispose();
    super.dispose();
  }

  Future<void> _act(
    String action, [
    Map<String, dynamic> body = const {},
  ]) async {
    if (widget.spectatorOnly) return;
    final ok = await c.act(action, body: body);
    if (!mounted) return;
    if (ok) {
      HapticFeedback.selectionClick();
      setState(() => _declare = false);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).boardGameActionFailed),
        ),
      );
      await c.refresh();
    }
  }

  Future<void> _play(Map<String, dynamic> card) async {
    if (!_turn) return;
    final version = c.version;
    String? color;
    final l = AppLocalizations.of(context);
    if (card['color'] == 'wild') {
      color = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l.cardsChooseColor),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final name in ['red', 'green', 'yellow', 'blue'])
                ListTile(
                  leading: Icon(Icons.circle, color: clashColor(name)),
                  title: Text(clashColorName(l, name)),
                  onTap: () => Navigator.pop(context, name),
                ),
            ],
          ),
        ),
      );
      if (!mounted || color == null || version != c.version || !_turn) return;
    }
    await _act('action', {
      'action': 'play',
      'card': card['id'],
      'color': color,
      'declare': _declare,
    });
  }

  Future<void> _end() async {
    final l = AppLocalizations.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.boardGameEnd),
        content: Text(l.boardGameEndConfirm),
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
    if (yes == true && mounted) await _act('finish');
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) {
        final lobby = c.session == null || c.status == 'lobby';
        final host =
            c.isHost ||
            widget.room.members.any(
              (u) => u.isMe && (u.isHost || u.isModerator),
            );
        final hand = (c.state['hand'] as List? ?? [])
            .cast<Map<String, dynamic>>();
        final legal = c.state['legal'] as List? ?? [];
        final counts = c.state['counts'] as List? ?? [];
        final top = c.state['top'] as Map<String, dynamic>?;
        final winner = c.state['winner'] as int?;
        final turn = c.state['turn'] as int? ?? 0;
        String playerName(int p) =>
            p < c.players.length ? c.players[p].name : '';
        return Scaffold(
          backgroundColor: AppPalette.of(context).bg,
          appBar: AppBar(
            title: Text(l.cardsTitle),
            actions: [
              if (!widget.spectatorOnly)
                GameInviteButton(roomId: widget.room.id, game: 'cards'),
              IconButton(
                icon: const Icon(Icons.info_outline),
                tooltip: l.ludoRulesTitle,
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(l.ludoRulesTitle),
                    content: SingleChildScrollView(child: Text(l.cardsRules)),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(l.ludoClose),
                      ),
                    ],
                  ),
                ),
              ),
              if (host && c.session != null && c.status != 'finished')
                IconButton(
                  onPressed: c.busy ? null : _end,
                  tooltip: l.boardGameEnd,
                  icon: const Icon(Icons.stop_circle_outlined),
                ),
            ],
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: ListView(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
                  children: [
                    Text(
                      widget.room.name,
                      textDirection: directionOf(widget.room.name),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppPalette.of(context).textSecondary,
                      ),
                    ),
                    if (c.loading) const LinearProgressIndicator(),
                    GameRewardNotice(session: c.session),
                    if (c.failed)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            children: [
                              Text(l.boardGameConnectionLost),
                              TextButton(
                                onPressed: c.refresh,
                                child: Text(l.boardGameRetry),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        for (var i = 0; i < c.players.length; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            width: 156,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppPalette.of(context).surface,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: !lobby && turn == i
                                    ? AppColors.gold
                                    : AppPalette.of(context).line,
                                width: 2,
                              ),
                            ),
                            child: Row(
                              children: [
                                AvatarCircle(user: c.players[i], size: 32),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        c.players[i].name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textDirection: directionOf(
                                          c.players[i].name,
                                        ),
                                      ),
                                      if (i < counts.length)
                                        Text(
                                          l.cardsCount(counts[i] as int),
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: AppPalette.of(context)
                                                .textSecondary,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    if (lobby) ...[
                      Center(
                        child: Transform.rotate(
                          angle: -.10,
                          child: const ClashCard(
                            color: 'wild',
                            value: 'wild',
                            width: 120,
                            height: 168,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        l.cardsLobby,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 20),
                      if (c.session == null && host && !widget.spectatorOnly)
                        FilledButton(
                          onPressed: c.busy || c.loading || c.failed
                              ? null
                              : () => _act('create'),
                          child: Text(l.boardGameCreate),
                        ),
                      if (c.session == null && !host)
                        Text(l.boardGameWaitHost, textAlign: TextAlign.center),
                      if (!widget.spectatorOnly &&
                          c.status == 'lobby' &&
                          c.myIndex == null &&
                          c.players.length < 4)
                        FilledButton(
                          onPressed: c.busy || c.failed
                              ? null
                              : () => _act('join'),
                          child: Text(l.boardGameJoin),
                        ),
                      if (c.myIndex != null)
                        Text(l.boardGameJoined, textAlign: TextAlign.center),
                      if (!widget.spectatorOnly &&
                          c.isHost &&
                          c.status == 'lobby')
                        FilledButton(
                          onPressed: c.busy || c.failed || c.players.length < 2
                              ? null
                              : () => _act('start'),
                          child: Text(l.boardGameStart),
                        ),
                    ] else ...[
                      Text(
                        winner != null
                            ? l.boardGameWinner(playerName(winner))
                            : c.status == 'finished'
                            ? l.boardGameFinished
                            : l.ludoTurn(playerName(turn)),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 22,
                          horizontal: 12,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(30),
                          gradient: RadialGradient(
                            colors: [
                              AppColors.micActive.withValues(alpha: .35),
                              AppPalette.of(context).surface,
                            ],
                          ),
                          border: Border.all(
                            color: AppPalette.of(context).line,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Semantics(
                              label: l.cardsDraw,
                              button: true,
                              child: GestureDetector(
                                onTap: _turn && c.state['drawn'] == null
                                    ? () => _act('action', {'action': 'draw'})
                                    : null,
                                child: const ClashCard(
                                  color: 'back',
                                  value: '',
                                  width: 92,
                                  height: 134,
                                ),
                              ),
                            ),
                            const SizedBox(width: 28),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 280),
                              child: top == null
                                  ? const SizedBox(width: 92, height: 134)
                                  : ClashCard(
                                      key: ValueKey(top['id']),
                                      color: top['color'] as String,
                                      value: top['value'] as String,
                                      width: 92,
                                      height: 134,
                                    ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.circle,
                            color: clashColor(
                              c.state['color'] as String? ?? 'wild',
                            ),
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            clashColorName(
                              l,
                              c.state['color'] as String? ?? 'wild',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Icon(
                            c.state['direction'] == 1
                                ? Icons.rotate_right
                                : Icons.rotate_left,
                            color: AppPalette.of(context).textSecondary,
                          ),
                        ],
                      ),
                      if (c.myIndex == null)
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            l.ludoSpectating,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      if (c.myIndex != null && c.status == 'active') ...[
                        const SizedBox(height: 20),
                        Text(
                          l.cardsHand,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          l.cardsHint,
                          style: TextStyle(
                            color: AppPalette.of(context).textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 148,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: hand.length,
                            separatorBuilder: (_, i) =>
                                const SizedBox(width: 8),
                            itemBuilder: (context, i) {
                              final card = hand[i],
                                  enabled =
                                      _turn && legal.contains(hand[i]['id']);
                              return Semantics(
                                button: true,
                                enabled: enabled,
                                label:
                                    '${clashColorName(l, card['color'] as String)} ${clashValueName(l, card['value'] as String)}',
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    top: enabled ? 0 : 8,
                                    bottom: enabled ? 8 : 0,
                                  ),
                                  child: InkWell(
                                    onTap: enabled ? () => _play(card) : null,
                                    borderRadius: BorderRadius.circular(16),
                                    child: ClashCard(
                                      color: card['color'] as String,
                                      value: card['value'] as String,
                                      width: 92,
                                      height: 134,
                                      highlight: enabled,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        if (hand.length == 2)
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            title: Text(l.cardsDeclare),
                            value: _declare,
                            onChanged: _turn
                                ? (v) => setState(() => _declare = v)
                                : null,
                          ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: _turn
                              ? () => _act('action', {
                                  'action': c.state['drawn'] == null
                                      ? 'draw'
                                      : 'pass',
                                })
                              : null,
                          icon: Icon(
                            c.state['drawn'] == null
                                ? Icons.add
                                : Icons.skip_next,
                          ),
                          label: Text(
                            c.busy
                                ? l.boardGameSending
                                : c.state['drawn'] == null
                                ? l.cardsDraw
                                : l.cardsPass,
                          ),
                        ),
                      ],
                      if (c.status == 'finished' && host)
                        FilledButton(
                          onPressed: c.busy ? null : () => _act('create'),
                          child: Text(l.ludoNewGame),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

Color clashColor(String color) => switch (color) {
  'red' => AppColors.danger,
  'green' => AppColors.success,
  'yellow' => AppColors.gold,
  'blue' => AppColors.accent,
  _ => AppColors.primary,
};
String clashColorName(AppLocalizations l, String color) => switch (color) {
  'red' => l.cardsRed,
  'green' => l.cardsGreen,
  'yellow' => l.cardsYellow,
  'blue' => l.cardsBlue,
  _ => l.cardsWild,
};
String clashValueName(AppLocalizations l, String value) => switch (value) {
  'skip' => l.cardsSkip,
  'reverse' => l.cardsReverse,
  'draw2' => l.cardsDrawTwo,
  'draw4' => l.cardsDrawFour,
  'wild' => l.cardsWild,
  _ => value,
};

/// Original card artwork using the app palette; symbols supplement colours.
class ClashCard extends StatelessWidget {
  const ClashCard({
    super.key,
    required this.color,
    required this.value,
    this.width = 92,
    this.height = 134,
    this.highlight = false,
  });
  final String color, value;
  final double width, height;
  final bool highlight;
  @override
  Widget build(BuildContext context) {
    final symbol = switch (value) {
      'skip' => '⊘',
      'reverse' => '⇄',
      'draw2' => '+2',
      'draw4' => '+4',
      'wild' => '✦',
      _ => value,
    };
    final back = color == 'back';
    Widget glyph(double size) {
      final icon = back || value == 'wild'
          ? Icons.auto_awesome
          : value == 'skip'
          ? Icons.block
          : value == 'reverse'
          ? Icons.swap_horiz
          : null;
      return icon != null
          ? Icon(icon, size: size, color: AppPalette.of(context).textPrimary)
          : Text(
              symbol,
              textDirection: TextDirection.ltr,
              style: TextStyle(
                fontSize: size,
                fontWeight: FontWeight.w900,
                color: AppPalette.of(context).textPrimary,
              ),
            );
    }

    return Container(
      width: width,
      height: height,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            clashColor(color),
            Color.lerp(clashColor(color), AppPalette.of(context).bg, .35)!,
          ],
        ),
        border: Border.all(
          color: highlight
              ? AppColors.gold
              : AppPalette.of(context).textPrimary.withValues(alpha: .5),
          width: highlight ? 3 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: clashColor(color).withValues(alpha: .18),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Stack(
        children: [
          Align(alignment: Alignment.topLeft, child: glyph(16)),
          Center(
            child: Container(
              width: width * .7,
              height: height * .58,
              decoration: BoxDecoration(
                color: AppPalette.of(context).bg.withValues(alpha: .18),
                borderRadius: BorderRadius.circular(40),
                border: Border.all(
                  color: AppPalette.of(context).textPrimary
                      .withValues(alpha: .35),
                ),
              ),
              child: Center(child: glyph(width * .40)),
            ),
          ),
          Align(
            alignment: Alignment.bottomRight,
            child: Icon(
              switch (color) {
                'red' => Icons.favorite,
                'green' => Icons.eco,
                'yellow' => Icons.wb_sunny,
                'blue' => Icons.water_drop,
                _ => Icons.auto_awesome,
              },
              size: 16,
              color: AppPalette.of(context).textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
