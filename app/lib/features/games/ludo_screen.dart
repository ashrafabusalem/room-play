import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/api/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../data/models.dart';
import '../../games/ludo_game.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/common.dart';
import '../auth/auth_controller.dart';
import 'ludo_painter.dart';
import 'game_invite_button.dart';
import 'game_reward_notice.dart';

class LudoScreen extends StatefulWidget {
  const LudoScreen({super.key, this.room, this.spectatorOnly = false});
  final Room? room;
  final bool spectatorOnly;

  @override
  State<LudoScreen> createState() => _LudoScreenState();
}

/// Kept here so room integration only needs to route to [LudoScreen].
class LudoRepository {
  LudoRepository(this.api);
  final ApiClient api;
  Future<Map<String, dynamic>> current(String room) =>
      api.get('/rooms/$room/board-games/ludo');
  Future<Map<String, dynamic>> create(String room) =>
      api.post('/rooms/$room/board-games/ludo');
  Future<Map<String, dynamic>> command(
    String id,
    String command, {
    Map<String, dynamic> body = const {},
  }) => api.post('/board-game-sessions/$id/$command', body: body);
}

class _LudoScreenState extends State<LudoScreen> with TickerProviderStateMixin {
  LudoGame _game = LudoGame();
  Map<String, dynamic>? _session;
  Timer? _poll;
  bool _initialized = false, _busy = false, _loading = false, _error = false;
  bool _loaded = false;
  int _generation = 0;
  int _shownDice = 1;
  int? _movingPlayer, _movingToken;
  double _from = 0, _to = 0;
  late final AnimationController _diceAnimation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );
  late final AnimationController _stepAnimation = AnimationController(
    vsync: this,
  );
  LudoRepository get _repo => LudoRepository(AuthScope.of(context).api);
  bool get _local => widget.room == null;
  String get _status => _session?['status'] as String? ?? 'lobby';
  bool get _isHost => _session?['is_host'] == true;
  bool get _isPlayer => _session?['is_player'] == true;
  int? get _myIndex => _session?['my_index'] as int?;
  List<dynamic> get _players => _session?['players'] as List? ?? const [];
  bool get _canPlay =>
      !widget.spectatorOnly &&
      !_busy &&
      _movingToken == null &&
      !_diceAnimation.isAnimating &&
      !_error &&
      (_local ||
          (_status == 'playing' || _status == 'active') &&
              _isPlayer &&
              _myIndex == _game.turn) &&
      _game.winner == null;
  bool get _roomHost =>
      widget.room?.members.any((u) => u.isMe && (u.isHost || u.isModerator)) ??
      false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      if (!_local) {
        _load();
        _poll = Timer.periodic(const Duration(seconds: 1), (_) => _load());
      }
    }
  }

  Future<void> _load() async {
    if (_loading || _busy || !mounted) return;
    _loading = true;
    final generation = _generation;
    try {
      final response = await _repo.current(widget.room!.id);
      if (!mounted || generation != _generation) return;
      await _accept(response);
      if (mounted) {
        setState(() {
          _error = false;
          _loaded = true;
        });
      }
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() {
          _error = true;
          _loaded = true;
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _accept(Map<String, dynamic> response) async {
    if (!mounted) return;
    final raw = response['session'];
    if (raw == null) {
      setState(() => _session = null);
      return;
    }
    final session = Map<String, dynamic>.from(raw as Map);
    // Also tolerate viewer metadata on the envelope.
    for (final key in ['is_host', 'is_player', 'my_index']) {
      if (response.containsKey(key)) session[key] = response[key];
    }
    final same = _session?['id'].toString() == session['id'].toString();
    final version = session['version'] as int;
    if (same && version < (_session!['version'] as int)) return;
    final state = session['state'];
    final status = session['status'];
    if (!same && status == 'lobby') _game = LudoGame();
    if (state is Map &&
        status != 'lobby' &&
        (state['tokens'] as List).length >= 2) {
      final next = LudoGame.fromJson(Map<String, dynamic>.from(state));
      if (same && version > (_session!['version'] as int)) {
        if (next.dice != null &&
            _game.dice == null &&
            !_diceAnimation.isAnimating) {
          await _diceAnimation.forward(from: 0);
          if (!mounted) return;
        }
        await _transition(next);
      } else {
        _game = next;
      }
      if (!mounted) return;
      _shownDice = next.dice ?? state['last_roll'] as int? ?? _shownDice;
    }
    setState(() => _session = session);
  }

  Future<void> _command(String command, {int? token}) async {
    if (widget.spectatorOnly) return;
    if (_busy || _movingToken != null || _diceAnimation.isAnimating) return;
    _generation++;
    setState(() {
      _busy = true;
      _error = false;
    });
    if (command == 'roll') _diceAnimation.repeat();
    try {
      final response = command == 'create'
          ? await _repo.create(widget.room!.id)
          : await _repo.command(
              _session!['id'].toString(),
              command == 'roll' || command == 'move' ? 'action' : command,
              body: command == 'roll' || command == 'move'
                  ? {
                      'version': _session!['version'],
                      'action': command,
                      'token': ?token,
                    }
                  : {'version': _session!['version']},
            );
      if (command == 'roll' &&
          mounted &&
          !MediaQuery.disableAnimationsOf(context)) {
        await Future<void>.delayed(const Duration(milliseconds: 650));
      }
      await _accept(response);
    } catch (_) {
      if (mounted) setState(() => _error = true);
      // A timed-out action may have succeeded. Retry refreshes state instead
      // of replaying a move or a random roll with a different version.
    } finally {
      if (mounted) {
        _diceAnimation.stop();
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _transition(LudoGame next) async {
    // Animate a single move through every intermediate square. Captures and
    // multi-version catch-up apply together at the end, from server state.
    final advances = <(int, int)>[];
    if (_game.players == next.players) {
      for (var p = 0; p < next.players; p++) {
        for (var t = 0; t < 4; t++) {
          if (next.tokens[p][t] > _game.tokens[p][t]) advances.add((p, t));
        }
      }
    }
    if (advances.length == 1 && !MediaQuery.disableAnimationsOf(context)) {
      final (p, t) = advances.single;
      _from = _game.tokens[p][t].toDouble();
      _to = next.tokens[p][t].toDouble();
      if (_to - _from <= 6) {
        setState(() {
          _movingPlayer = p;
          _movingToken = t;
        });
        _stepAnimation.duration = Duration(
          milliseconds: ((_to - _from) * 130).round(),
        );
        await _stepAnimation.forward(from: 0);
        if (!mounted) return;
      }
    }
    setState(() {
      _game = next;
      _movingPlayer = null;
      _movingToken = null;
    });
  }

  Future<void> _roll() async {
    if (!_canPlay || _game.dice != null) return;
    HapticFeedback.lightImpact();
    if (!_local) {
      await _command('roll');
      return;
    }
    setState(() => _busy = true);
    if (!MediaQuery.disableAnimationsOf(context)) {
      await _diceAnimation.forward(from: 0);
      if (!mounted) return;
    }
    final value = math.Random().nextInt(6) + 1;
    setState(() {
      _shownDice = value;
      _game = _game.roll(value);
      _busy = false;
    });
  }

  Future<void> _move(int token) async {
    if (!_canPlay || !_game.legal.contains(token)) return;
    HapticFeedback.selectionClick();
    if (!_local) {
      await _command('move', token: token);
      return;
    }
    setState(() => _busy = true);
    await _transition(_game.move(token));
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _endGame() async {
    final l = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.ludoEndGame),
        content: Text(l.ludoEndConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.ludoCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.ludoConfirm),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted && _status != 'finished') {
      await _command('finish');
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    _diceAnimation.dispose();
    _stepAnimation.dispose();
    super.dispose();
  }

  String _name(AppLocalizations l, int player) =>
      !_local && player < _players.length
      ? (_players[player] as Map)['name'] as String? ?? l.ludoPlayer(player + 1)
      : l.ludoPlayer(player + 1);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppPalette.of(context).bg,
      appBar: AppBar(
        title: Text(l.ludoTitle),
        actions: [
          if (widget.room != null && !widget.spectatorOnly)
            GameInviteButton(roomId: widget.room!.id, game: 'ludo'),
          IconButton(
            tooltip: l.ludoRulesTitle,
            icon: const Icon(Icons.info_outline),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(l.ludoRulesTitle),
                content: SingleChildScrollView(child: Text(l.ludoRules)),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(l.ludoClose),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: SingleChildScrollView(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_error) _errorCard(l),
                  if (!_local && !_loaded && !_error)
                    const Center(child: CircularProgressIndicator())
                  else if (!_local && (_session == null || _status == 'lobby'))
                    _lobby(l)
                  else ...[
                    _playersPanel(l),
                    GameRewardNotice(session: _session),
                    const SizedBox(height: 20),
                    _board(l),
                    const SizedBox(height: 24),
                    _controls(l),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _errorCard(AppLocalizations l) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Text(l.ludoConnectionError, textAlign: TextAlign.center),
          TextButton.icon(
            onPressed: _loading || _busy ? null : _load,
            icon: const Icon(Icons.refresh),
            label: Text(l.ludoRetry),
          ),
        ],
      ),
    ),
  );

  Widget _lobby(AppLocalizations l) => Column(
    children: [
      const SizedBox(height: 28),
      const Icon(Icons.casino_rounded, size: 72, color: AppColors.gold),
      const SizedBox(height: 16),
      Text(l.ludoLobbyTitle, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 8),
      Text(
        l.ludoLobbyBody,
        textAlign: TextAlign.center,
        style: TextStyle(color: AppPalette.of(context).textSecondary),
      ),
      const SizedBox(height: 24),
      if (_session != null) ...[
        _playersPanel(l),
        const SizedBox(height: 20),
        if (!widget.spectatorOnly && !_isPlayer && _players.length < 4)
          FilledButton(
            onPressed: _busy || _error ? null : () => _command('join'),
            child: Text(l.ludoJoin),
          ),
        if (_isHost && !widget.spectatorOnly)
          FilledButton(
            onPressed:
                _busy || _error || _players.length < 2 || _players.length > 4
                ? null
                : () => _command('start'),
            child: Text(l.ludoStart),
          )
        else
          Text(l.ludoWaitingHost, textAlign: TextAlign.center),
        if (_isHost && !widget.spectatorOnly)
          TextButton(
            onPressed: _busy || _error ? null : _endGame,
            child: Text(l.ludoEndGame),
          ),
      ] else if (_roomHost && !widget.spectatorOnly)
        FilledButton(
          onPressed: _busy || _error ? null : () => _command('create'),
          child: Text(l.ludoCreate),
        )
      else
        Text(l.ludoWaitingHost, textAlign: TextAlign.center),
      if (_busy)
        const Padding(
          padding: EdgeInsets.all(16),
          child: LinearProgressIndicator(),
        ),
    ],
  );

  Widget _playersPanel(AppLocalizations l) {
    final count = _local ? _game.players : _players.length;
    return LayoutBuilder(
      builder: (context, constraints) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var p = 0; p < count && p < 4; p++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: (constraints.maxWidth - 8) / 2,
              padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 8, 8),
              decoration: BoxDecoration(
                color: LudoPainter.colors[p].withValues(alpha: .10),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  width: 1.5,
                  color: (_local || _status != 'lobby') && _game.turn == p
                      ? LudoPainter.colors[p]
                      : AppPalette.of(context).line,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _game.winner == p
                        ? Icons.emoji_events_rounded
                        : Icons.person_rounded,
                    color: LudoPainter.colors[p],
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _name(l, p),
                          textDirection: directionOf(_name(l, p)),
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (_local || _status != 'lobby') ...[
                          Text(
                            l.ludoHomeCount(
                              _game.tokens[p].where((v) => v == 57).length,
                            ),
                            style: TextStyle(
                              color: AppPalette.of(context).textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _board(AppLocalizations l) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: LudoPainter.colors[_game.turn].withValues(alpha: .13),
          blurRadius: 32,
          spreadRadius: 2,
        ),
      ],
    ),
    child: AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final rtl = Directionality.of(context) == TextDirection.rtl;
          return AnimatedBuilder(
            animation: _stepAnimation,
            builder: (context, _) => Stack(
              children: [
                Positioned.fill(
                  child: Transform.flip(
                    flipX: rtl,
                    child: CustomPaint(
                      painter: LudoPainter(
                        game: _game,
                        movingPlayer: _movingPlayer,
                        movingToken: _movingToken,
                        movingProgress: _movingToken == null
                            ? null
                            : _from + (_to - _from) * _stepAnimation.value,
                        highlight: _canPlay,
                      ),
                    ),
                  ),
                ),
                // Separate semantic targets preserve keyboard and screen-reader play.
                if (_canPlay)
                  for (final t in _game.legal) _tokenTarget(l, t, width, rtl),
              ],
            ),
          );
        },
      ),
    ),
  );

  Widget _tokenTarget(AppLocalizations l, int token, double width, bool rtl) {
    final pos =
        LudoPainter.tokenPosition(_game, _game.turn, token) +
        const Offset(.5, .5);
    final target = math.max(24.0, width / 15 * .85);
    return Positioned(
      left: (rtl ? 15 - pos.dx : pos.dx) / 15 * width - target / 2,
      top: pos.dy / 15 * width - target / 2,
      width: target,
      height: target,
      child: Semantics(
        button: true,
        label: l.ludoMoveToken(token + 1),
        child: Material(
          color: AppPalette.of(context).textPrimary.withValues(alpha: 0),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => _move(token),
          ),
        ),
      ),
    );
  }

  Widget _controls(AppLocalizations l) {
    final winner = _game.winner;
    final ended = !_local && _status == 'finished';
    final message = winner != null
        ? l.ludoWinner(_name(l, winner))
        : !_local && !_isPlayer
        ? l.ludoSpectating
        : _game.dice != null
        ? l.ludoChooseToken
        : l.ludoRollHint;
    return Column(
      children: [
        Text(
          ended && winner == null
              ? l.ludoGameEnded
              : winner != null
              ? l.ludoWinner(_name(l, winner))
              : l.ludoTurn(_name(l, _game.turn)),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        if (winner == null && !ended)
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: AppPalette.of(context).textSecondary),
          ),
        const SizedBox(height: 18),
        if (winner == null && !ended) ...[
          AnimatedBuilder(
            animation: _diceAnimation,
            builder: (context, _) {
              final spinning = _diceAnimation.isAnimating;
              final face = spinning
                  ? 1 + (_diceAnimation.value * 24).floor() % 6
                  : _shownDice;
              return Semantics(
                label: l.ludoDiceValue(face),
                child: Transform.rotate(
                  angle: spinning
                      ? math.sin(_diceAnimation.value * math.pi * 6) * .16
                      : 0,
                  child: Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      color: AppPalette.of(context).textPrimary,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: .25),
                          blurRadius: 24,
                        ),
                      ],
                    ),
                    child: CustomPaint(painter: _DicePainter(face)),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _canPlay && _game.dice == null ? _roll : null,
            icon: const Icon(Icons.casino_outlined),
            label: Text(l.ludoRoll),
          ),
          if (_canPlay && _game.legal.isNotEmpty)
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                for (final token in _game.legal)
                  OutlinedButton(
                    onPressed: () => _move(token),
                    child: Text(l.ludoMoveToken(token + 1)),
                  ),
              ],
            ),
        ],
        if (_local) ...[
          const SizedBox(height: 20),
          Text(
            l.ludoLocalPractice,
            style: TextStyle(color: AppPalette.of(context).textSecondary),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final count in [2, 3, 4])
                ChoiceChip(
                  label: Text(l.ludoPlayerCount(count)),
                  selected: _game.players == count,
                  onSelected: _busy ? null : (_) => _restart(count),
                ),
            ],
          ),
          TextButton(
            onPressed: _busy ? null : () => _restart(_game.players),
            child: Text(l.ludoNewGame),
          ),
        ],
        if (!_local &&
            _status == 'finished' &&
            _isHost &&
            !widget.spectatorOnly)
          FilledButton(
            onPressed: _busy || _error ? null : () => _command('create'),
            child: Text(l.ludoNewGame),
          ),
        if (!_local &&
            _status != 'finished' &&
            _isHost &&
            !widget.spectatorOnly)
          TextButton(
            onPressed: _busy || _error ? null : _endGame,
            child: Text(l.ludoEndGame),
          ),
      ],
    );
  }

  void _restart(int players) => setState(() {
    _game = LudoGame(players: players);
    _shownDice = 1;
  });
}

class _DicePainter extends CustomPainter {
  const _DicePainter(this.value);
  final int value;
  @override
  void paint(Canvas canvas, Size size) {
    final dots = <Offset>[
      if (value.isOdd) const Offset(.5, .5),
      if (value >= 2) ...[const Offset(.28, .28), const Offset(.72, .72)],
      if (value >= 4) ...[const Offset(.72, .28), const Offset(.28, .72)],
      if (value == 6) ...[const Offset(.28, .5), const Offset(.72, .5)],
    ];
    for (final dot in dots) {
      canvas.drawCircle(
        Offset(dot.dx * size.width, dot.dy * size.height),
        size.width * .065,
        Paint()..color = AppColors.bgElevated,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DicePainter oldDelegate) =>
      oldDelegate.value != value;
}
