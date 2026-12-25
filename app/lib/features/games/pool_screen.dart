import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../data/board_game_connection.dart';
import '../../games/pool_table.dart';
import '../../games/pool_rules.dart';
import '../../games/pool_audio.dart';
import '../../l10n/gen/app_localizations.dart';
import 'pool_painter.dart';
import 'game_invite_button.dart';
import 'game_reward_notice.dart';

class PoolScreen extends StatefulWidget {
  const PoolScreen({
    super.key,
    this.platformEffects = true,
    this.connection,
    this.spectatorOnly = false,
  });
  final bool platformEffects;
  final BoardGameConnection? connection;
  final bool spectatorOnly;
  @override
  State<PoolScreen> createState() => _PoolScreenState();
}

class _PoolScreenState extends State<PoolScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  PoolTable _table = PoolTable(match: true);
  final _audio = PoolAudio();
  late final Ticker _ticker;
  Duration _previous = Duration.zero;
  double _angle = 0, _power = 0, _strike = 0, _fine = 0;
  Offset _spin = Offset.zero;
  bool _striking = false, _sound = true;
  int _remoteVersion = -1, _seenShotVersion = -1;
  String? _remoteId;
  bool get _remote => widget.connection != null;
  bool get _idle =>
      !widget.spectatorOnly &&
      !_table.moving &&
      !_striking &&
      !_table.finished &&
      (!_remote ||
          (!widget.connection!.busy &&
              !widget.connection!.failed &&
              widget.connection!.status == 'active' &&
              widget.connection!.myIndex == _table.rules.player));
  bool get _needCall =>
      _table.match &&
      !_table.rules.breakShot &&
      _table.rules.groupFor(_table.rules.player) != null &&
      !_table.remaining.any((n) => _table.rules.owns(n, _table.rules.player));
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.platformEffects) {
      unawaited(
        SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]),
      );
      unawaited(
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky),
      );
      unawaited(_audio.init());
    }
    _ticker = createTicker((elapsed) {
      final dt = (elapsed - _previous).inMicroseconds / 1000000;
      _previous = elapsed;
      setState(() {
        if (_striking) {
          _strike += dt / 0.18;
          if (_strike >= 1) {
            _striking = false;
            _table.shoot(_angle, _power, spin: _spin);
            if (widget.platformEffects) {
              unawaited(HapticFeedback.lightImpact());
              if (_sound) unawaited(_audio.play(_power));
            }
            _power = 0;
            _spin = Offset.zero;
          }
        } else {
          final pockets = _table.pocketEvents;
          _table.step(dt);
          if (widget.platformEffects && _sound) {
            if (_table.pocketEvents > pockets) {
              unawaited(_audio.play(.7, pocket: true));
            } else if (_table.impact > .06) {
              unawaited(_audio.play(_table.impact));
            }
          }
        }
      });
      if (!_striking && !_table.animating) {
        _ticker.stop();
        if (_remote) _syncRemote();
      }
    });
    widget.connection?.addListener(_syncRemote);
    if (_remote) _syncRemote();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if ((_striking || _table.animating) && !_ticker.isActive) {
        _previous = Duration.zero;
        _ticker.start();
      }
    } else {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    widget.connection?.removeListener(_syncRemote);
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    if (widget.platformEffects) {
      unawaited(_audio.dispose());
      unawaited(SystemChrome.setPreferredOrientations([]));
      unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    }
    super.dispose();
  }

  void _aim(Offset point, Size size) {
    if (!_idle) return;
    final p =
        Offset(point.dx / size.width * 1100, point.dy / size.height * 600) -
        poolInset;
    if (_needCall && !_table.placing) {
      final pocket = PoolTable.pockets.indexWhere((q) => (q - p).distance < 50);
      if (pocket >= 0) {
        setState(() => _table.calledPocket = pocket);
        return;
      }
    }
    if (_remote && _table.placing) {
      unawaited(_remoteAction({'action': 'place', 'x': p.dx, 'y': p.dy}));
      return;
    }
    setState(() {
      if (_table.placing) {
        _table.placeCue(p);
      } else {
        _angle = math.atan2(
          p.dy - _table.cue.position.dy,
          p.dx - _table.cue.position.dx,
        );
      }
    });
  }

  void _shoot() {
    if (!_idle || _table.placing || _power < .025) {
      setState(() => _power = 0);
      return;
    }
    if (_needCall && _table.calledPocket == null) {
      setState(() => _power = 0);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).poolCallPocket)),
      );
      return;
    }
    if (_remote) {
      unawaited(
        _remoteAction({
          'action': 'shoot',
          'angle': _angle,
          'power': _power,
          'spin_x': _spin.dx,
          'spin_y': _spin.dy,
          'called_pocket': _table.calledPocket,
        }),
      );
      return;
    }
    setState(() {
      _striking = true;
      _strike = 0;
    });
    _previous = Duration.zero;
    _ticker.start();
  }

  String _status(AppLocalizations l) {
    if (_remote && widget.connection!.failed) return l.boardGameConnectionLost;
    if (_remote && widget.connection!.busy) return l.boardGameSending;
    if (_table.finished) {
      if (_remote) {
        final winner = _table.rules.winner;
        if (_table.rules.playerCount == 4 && winner != null) {
          return l.poolTeamWinner(winner + 1);
        }
        final players = widget.connection!.players;
        return winner != null && winner < players.length
            ? l.boardGameWinner(players[winner].name)
            : l.boardGameFinished;
      }
      return _table.match
          ? l.poolWinner((_table.rules.winner ?? 0) + 1)
          : _table.won
          ? l.poolWon
          : l.poolLost;
    }
    if (_table.moving || _striking) return l.poolRolling;
    if (_remote && widget.connection!.myIndex != _table.rules.player) {
      final players = widget.connection!.players;
      return _table.rules.player < players.length
          ? l.boardGameTurn(players[_table.rules.player].name)
          : l.boardGameWaitHost;
    }
    if (_table.placing) {
      final reason = switch (_table.rules.foul) {
        PoolFoul.noContact => l.poolNoContact,
        PoolFoul.wrongBall => l.poolWrongBall,
        PoolFoul.noRail => l.poolNoRail,
        PoolFoul.illegalBreak => l.poolIllegalBreak,
        _ => l.poolScratch,
      };
      return '$reason · ${l.poolBallInHand}';
    }
    if (_needCall && _table.calledPocket == null) return l.poolCallPocket;
    return _table.rules.breakShot && _table.match
        ? l.poolBreakHint
        : l.poolAimHint;
  }

  Future<void> _menu() async {
    final l = AppLocalizations.of(context);
    if (_remote) {
      final c = widget.connection!;
      if (!c.isHost || widget.spectatorOnly) return;
      if (c.status == 'finished') {
        final playerCount = await showDialog<int>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(l.poolChooseFormat),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, 2),
                child: Text(l.poolSinglesMatch),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, 4),
                child: Text(l.poolDoublesMatch),
              ),
            ],
          ),
        );
        if (playerCount != null && mounted) {
          await c.act('create', body: {'player_count': playerCount});
        }
        return;
      }
      final confirmed = await showDialog<bool>(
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
      if (confirmed == true && mounted) {
        await c.act('finish');
      }
      return;
    }
    final mode = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.poolReset),
        content: Text(l.poolModeHelp),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.poolPractice),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.poolLocalMatch),
          ),
        ],
      ),
    );
    if (mode != null && mounted) {
      _ticker.stop();
      setState(() {
        _table = PoolTable(match: mode);
        _angle = 0;
        _power = 0;
        _spin = Offset.zero;
        _striking = false;
      });
    }
  }

  Future<void> _remoteAction(Map<String, dynamic> body) async {
    final c = widget.connection!;
    final ok = await c.act('action', body: body);
    if (!mounted) return;
    if (!ok) {
      setState(() => _power = 0);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).boardGameActionFailed),
        ),
      );
      await c.refresh();
    }
  }

  void _loadRemoteState(Map<String, dynamic> state) {
    final oldOrder = {
      for (final b in _table.balls)
        if (b.pocketed) b.number: b.returnOrder,
    };
    _table = PoolTable(match: true);
    final balls = state['balls'] as List? ?? [];
    for (final raw in balls.whereType<Map<String, dynamic>>()) {
      final number = (raw['number'] as num).toInt();
      if (number < 0 || number >= _table.balls.length) continue;
      final b = _table.balls.firstWhere((b) => b.number == number);
      b.position = Offset(
        (raw['x'] as num).toDouble(),
        (raw['y'] as num).toDouble(),
      );
      b.pocketed = raw['pocketed'] == true;
      b.returnOrder = oldOrder[b.number] ?? b.number;
    }
    _table.rules.player = (state['player'] as num?)?.toInt() ?? 0;
    _table.rules.playerCount = (state['player_count'] as num?)?.toInt() ?? 2;
    _table.rules.playerOneGroup = switch (state['player_one_group']) {
      'solids' => PoolGroup.solids,
      'stripes' => PoolGroup.stripes,
      _ => null,
    };
    _table.rules.breakShot = state['break_shot'] == true;
    _table.rules.ballInHand = state['ball_in_hand'] == true;
    _table.rules.foul = PoolFoul.values
        .where((v) => v.name == state['foul'])
        .firstOrNull;
    _table.rules.winner = (state['winner'] as num?)?.toInt();
    _table.scratch = _table.cue.pocketed;
    _table.finished =
        _table.rules.winner != null || widget.connection!.status == 'finished';
  }

  void _syncRemote() {
    if (!mounted) return;
    final c = widget.connection!;
    if (_remoteId != c.id) {
      _remoteVersion = -1;
      _seenShotVersion = -1;
      _remoteId = c.id;
    }
    if (_table.animating || _striking) {
      setState(() {});
      return;
    }
    final state = c.state;
    final shotVersion = (state['last_shot_version'] as num?)?.toInt() ?? -1;
    final shot = state['last_shot'];
    final replay =
        _remoteVersion >= 0 &&
        shotVersion > _seenShotVersion &&
        shot is Map<String, dynamic>;
    setState(() {
      if (replay) {
        _loadRemoteState(shot['before'] as Map<String, dynamic>);
        _table.finished = false;
        _table.calledPocket = (shot['called_pocket'] as num?)?.toInt();
        _angle = (shot['angle'] as num).toDouble();
        _power = (shot['power'] as num).toDouble();
        _spin = Offset(
          (shot['spin_x'] as num?)?.toDouble() ?? 0,
          (shot['spin_y'] as num?)?.toDouble() ?? 0,
        );
        _striking = true;
        _strike = 0;
      } else if (c.version != _remoteVersion) {
        _loadRemoteState(state);
      }
      _seenShotVersion = shotVersion;
      // Reapply authoritative final positions once the visual replay has settled.
      _remoteVersion = replay ? -2 : c.version;
    });
    if (replay) {
      _previous = Duration.zero;
      _ticker.start();
    }
  }

  void _help() {
    final l = AppLocalizations.of(context);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.poolHowTo),
        content: SingleChildScrollView(
          child: Text(
            _remote && _table.rules.playerCount == 4
                ? l.poolDoublesRulesHelp
                : l.poolRulesHelp,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.poolBackToGame),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final portrait = constraints.maxHeight > constraints.maxWidth;
          return RotatedBox(
            quarterTurns: portrait ? 1 : 0,
            child: SafeArea(
              child: Column(
                children: [
                  if (_remote)
                    GameRewardNotice(session: widget.connection!.session),
                  SizedBox(
                    height: 58,
                    child: Row(
                      children: [
                        const BackButton(),
                        Expanded(child: _player(0, l)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                l.poolTitle,
                                style: const TextStyle(
                                  letterSpacing: 3,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.gold,
                                ),
                              ),
                              Text(
                                _remote
                                    ? _table.rules.playerCount == 4
                                          ? l.poolDoublesMatch
                                          : l.boardGameRoomMatch
                                    : _table.match
                                    ? l.poolLocalMatch
                                    : l.poolPractice,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: AppPalette.of(context).textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(child: _player(1, l)),
                        if (_remote && !widget.spectatorOnly)
                          GameInviteButton(
                            roomId: widget.connection!.roomId,
                            game: 'pool',
                          ),
                        IconButton(
                          tooltip: l.poolHowTo,
                          onPressed: _help,
                          icon: const Icon(
                            Icons.help_outline_rounded,
                            size: 20,
                          ),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (v) {
                            if (v == 'new') {
                              _menu();
                            } else {
                              setState(() => _sound = !_sound);
                            }
                          },
                          itemBuilder: (_) => [
                            if ((!_remote || widget.connection!.isHost) &&
                                !widget.spectatorOnly)
                              PopupMenuItem(
                                value: 'new',
                                child: Text(l.poolReset),
                              ),
                            PopupMenuItem(
                              value: 'sound',
                              child: Text(_sound ? l.poolMute : l.poolUnmute),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Row(
                      children: [
                        SizedBox(
                          width: 62,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                l.poolPower,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: AppPalette.of(context).textSecondary,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 4,
                                  ),
                                  child: LayoutBuilder(
                                    builder: (context, c) {
                                      return Semantics(
                                        label: l.poolPullRelease,
                                        child: GestureDetector(
                                          onVerticalDragStart:
                                              _idle && !_table.placing
                                              ? (_) =>
                                                    setState(() => _power = 0)
                                              : null,
                                          onVerticalDragUpdate:
                                              _idle && !_table.placing
                                              ? (d) => setState(
                                                  () => _power =
                                                      (_power +
                                                              d.delta.dy /
                                                                  (c.maxHeight *
                                                                      .8))
                                                          .clamp(0.0, 1.0),
                                                )
                                              : null,
                                          onVerticalDragEnd: (_) => _shoot(),
                                          onVerticalDragCancel: () =>
                                              setState(() => _power = 0),
                                          child: Container(
                                            decoration: BoxDecoration(
                                              color: AppPalette.of(context)
                                                  .surfaceHigh,
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                              border: Border.all(
                                                color: AppPalette.of(context)
                                                    .line,
                                              ),
                                            ),
                                            child: Stack(
                                              children: [
                                                Positioned.fill(
                                                  child: Padding(
                                                    padding:
                                                        const EdgeInsets.all(5),
                                                    child: Align(
                                                      alignment: Alignment
                                                          .bottomCenter,
                                                      child: FractionallySizedBox(
                                                        heightFactor: _power,
                                                        child: Container(
                                                          decoration: BoxDecoration(
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  12,
                                                                ),
                                                            gradient: const LinearGradient(
                                                              begin: Alignment
                                                                  .bottomCenter,
                                                              end: Alignment
                                                                  .topCenter,
                                                              colors: [
                                                                AppColors
                                                                    .success,
                                                                AppColors.gold,
                                                                AppColors
                                                                    .danger,
                                                              ],
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                Align(
                                                  alignment: Alignment(
                                                    0,
                                                    -.85 + 1.7 * _power,
                                                  ),
                                                  child: Container(
                                                    height: 16,
                                                    margin:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 2,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: AppPalette.of(
                                                        context,
                                                      ).textPrimary,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            5,
                                                          ),
                                                      boxShadow: [
                                                        BoxShadow(
                                                          color: AppPalette.of(
                                                            context,
                                                          ).bg,
                                                          blurRadius: 4,
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              Text(
                                '${(_power * 100).round()}%',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppColors.gold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Center(
                            child: AspectRatio(
                              aspectRatio: 1100 / 600,
                              child: LayoutBuilder(
                                builder: (context, c) {
                                  final size = Size(c.maxWidth, c.maxHeight);
                                  return GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTapDown: (d) =>
                                        _aim(d.localPosition, size),
                                    onPanStart: (d) =>
                                        _aim(d.localPosition, size),
                                    onPanUpdate: (d) =>
                                        _aim(d.localPosition, size),
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        RepaintBoundary(
                                          child: CustomPaint(
                                            painter: PoolClothPainter(),
                                          ),
                                        ),
                                        CustomPaint(
                                          painter: PoolActionPainter(
                                            _table,
                                            _angle,
                                            _striking
                                                ? _power * (1 - _strike)
                                                : _power,
                                            _strike,
                                          ),
                                        ),
                                        if (_table.finished)
                                          Center(
                                            child: Container(
                                              padding: const EdgeInsets.all(18),
                                              decoration: BoxDecoration(
                                                color: AppPalette.of(context)
                                                    .bgElevated
                                                    .withValues(alpha: .94),
                                                borderRadius:
                                                    BorderRadius.circular(18),
                                                border: Border.all(
                                                  color: AppColors.gold,
                                                ),
                                              ),
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Icon(
                                                    Icons.emoji_events_rounded,
                                                    color: AppColors.gold,
                                                    size: 32,
                                                  ),
                                                  Text(
                                                    _status(l),
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                  TextButton(
                                                    onPressed: _menu,
                                                    child: Text(l.poolReset),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 82,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                l.poolSpin,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: AppPalette.of(context).textSecondary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              GestureDetector(
                                onTapDown: _idle
                                    ? (d) => _setSpin(d.localPosition)
                                    : null,
                                onPanUpdate: _idle
                                    ? (d) => _setSpin(d.localPosition)
                                    : null,
                                child: Container(
                                  width: 58,
                                  height: 58,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(
                                      center: Alignment(-.4, -.4),
                                      colors: [
                                        AppPalette.of(context).textPrimary,
                                        AppPalette.of(context).textSecondary,
                                        AppPalette.of(context).textTertiary,
                                      ],
                                      stops: [0, .75, 1],
                                    ),
                                  ),
                                  child: Stack(
                                    children: [
                                      Center(
                                        child: Icon(
                                          Icons.add,
                                          color: AppPalette.of(context)
                                              .textTertiary,
                                          size: 22,
                                        ),
                                      ),
                                      Positioned(
                                        left: 25 + _spin.dx * 20,
                                        top: 25 + _spin.dy * 20,
                                        child: Container(
                                          width: 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: AppColors.danger,
                                            border: Border.all(
                                              color: AppPalette.of(context)
                                                  .textPrimary,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: _idle
                                    ? () => setState(() => _spin = Offset.zero)
                                    : null,
                                child: Text(
                                  l.poolCenterSpin,
                                  style: const TextStyle(fontSize: 10),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(16, 3, 16, 0),
                    child: Text(
                      _status(l),
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        color: _table.placing
                            ? AppColors.gold
                            : AppPalette.of(context).textSecondary,
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 34,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          l.poolFineAim,
                          style: TextStyle(
                            fontSize: 10,
                            color: AppPalette.of(context).textSecondary,
                          ),
                        ),
                        SizedBox(
                          width: 230,
                          child: Directionality(
                            textDirection: TextDirection.ltr,
                            child: Slider(
                              value: _fine,
                              min: -1,
                              max: 1,
                              onChanged: _idle && !_table.placing
                                  ? (v) => setState(() {
                                      _angle += (v - _fine) * .12;
                                      _fine = v;
                                    })
                                  : null,
                              onChangeEnd: (_) => setState(() => _fine = 0),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _setSpin(Offset p) {
    var v = (p - const Offset(29, 29)) / 23;
    if (v.distance > 1) v /= v.distance;
    setState(() => _spin = v);
  }

  Widget _player(int player, AppLocalizations l) {
    final doubles = _remote && _table.rules.playerCount == 4;
    final active =
        _table.match &&
        (doubles
            ? _table.rules.player % 2 == player
            : _table.rules.player == player) &&
        !_table.finished;
    final group = _table.rules.groupFor(player);
    final numbers = group == null
        ? <int>[]
        : [
            for (var n = 1; n <= 15; n++)
              if (_table.rules.owns(n, player)) n,
          ];
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: active
            ? AppColors.micActive.withValues(alpha: .24)
            : AppPalette.of(context).surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: active ? AppColors.gold : AppPalette.of(context).line,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (doubles)
            Text(
              l.poolTeam(player + 1),
              style: const TextStyle(fontSize: 10, color: AppColors.gold),
            ),
          Text(
            doubles && widget.connection!.players.length == 4
                ? '${widget.connection!.players[player].name} · ${widget.connection!.players[player + 2].name}'
                : _remote && player < widget.connection!.players.length
                ? widget.connection!.players[player].name
                : l.poolPlayer(player + 1),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: active
                  ? AppColors.gold
                  : AppPalette.of(context).textPrimary,
            ),
          ),
          if (numbers.isEmpty)
            Text(
              _table.match ? l.poolOpenTable : l.poolPractice,
              style: TextStyle(
                fontSize: 9,
                color: AppPalette.of(context).textSecondary,
              ),
              maxLines: 1,
            )
          else
            Row(
              children: [
                for (final n in numbers)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 3),
                    child: Opacity(
                      opacity: _table.remaining.contains(n) ? 1 : .20,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: PoolActionPainter.colors[(n - 1) % 7],
                          border: Border.all(
                            color: group == PoolGroup.stripes
                                ? AppPalette.of(context).textPrimary
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            '$n',
                            style: TextStyle(
                              fontSize: 7,
                              fontWeight: FontWeight.bold,
                              color: AppPalette.of(context).textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
