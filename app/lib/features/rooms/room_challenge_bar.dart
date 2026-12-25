import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../data/models.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/avatar.dart';
import '../../widgets/game_motion.dart';
import 'room_spectacle.dart';
import '../auth/auth_controller.dart';

class RoomChallengeBar extends StatefulWidget {
  const RoomChallengeBar({
    super.key,
    required this.room,
    required this.canManage,
  });
  final Room room;
  final bool canManage;
  @override
  State<RoomChallengeBar> createState() => RoomChallengeBarState();
}

class RoomChallengeBarState extends State<RoomChallengeBar> {
  Timer? _poll, _tick;
  Map<String, dynamic>? challenge;
  DateTime received = DateTime.now();
  bool loading = false, started = false;
  int get remaining => challenge == null
      ? 0
      : (((challenge!['remaining_ms'] as num?)?.toInt() ?? 0) -
                DateTime.now().difference(received).inMilliseconds)
            .clamp(0, 600000);
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (started) return;
    started = true;
    unawaited(load());
    _poll = Timer.periodic(
      const Duration(seconds: 2),
      (_) => unawaited(load()),
    );
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && challenge?['active'] == true) setState(() {});
    });
  }

  Future<void> load() async {
    if (loading || AuthScope.maybeOf(context)?.token == null) return;
    loading = true;
    try {
      final data = await AuthScope.of(context).api
          .get('/rooms/${widget.room.id}/challenge');
      if (mounted) {
        setState(() {
          challenge = data['challenge'] as Map<String, dynamic>?;
          received = DateTime.now();
        });
      }
    } catch (_) {
    } finally {
      loading = false;
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    _tick?.cancel();
    super.dispose();
  }

  Future<void> manage() async {
    final l = AppLocalizations.of(context);
    if (challenge?['active'] == true && remaining > 0) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l.roomBattleStop),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.commonCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l.roomBattleStop),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
      try {
        await AuthScope.of(context).api.delete(
          '/rooms/${widget.room.id}/challenge?challenge_id=${challenge!['id']}',
        );
        await load();
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(l.errorNetwork)));
        }
      }
    } else {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (ctx) => _ChallengeEditor(room: widget.room),
      );
      if (mounted) await load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), p = AppPalette.of(context);
    if (challenge == null) return const SizedBox.shrink();
    final a = (challenge!['score_a'] as num?)?.toInt() ?? 0,
        b = (challenge!['score_b'] as num?)?.toInt() ?? 0;
    final finished = challenge!['active'] == false;
    final seconds = (remaining + 999) ~/ 1000;
    Widget team(String key, String label, int score) => Expanded(
      child: Row(
        children: [
          if (finished && score > (key == 'team_a' ? b : a))
            const Icon(
              Icons.emoji_events_rounded,
              color: AppColors.gold,
              size: 16,
            ),
          for (final user in (challenge![key] as List? ?? []).take(2))
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 3),
              child: AvatarCircle(
                user: AppUser.fromJson(Map<String, dynamic>.from(user as Map)),
                size: 22,
              ),
            ),
          Expanded(
            child: Text(
              '$label  $score',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    return Material(
      color: p.surface.withValues(alpha: .85),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: widget.canManage ? manage : null,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            children: [
              Row(
                children: [
                  team('team_a', l.roomBattleTeamA, a),
                  AnimatedSwitcher(
                    duration: gameMotionDuration(context, 210),
                    transitionBuilder: (child, animation) =>
                        ScaleTransition(scale: animation, child: child),
                    child: Text(
                      !finished
                          ? '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}'
                          : a == b
                          ? l.roomBattleTie
                          : l.roomBattleFinished,
                      key: ValueKey((seconds, finished)),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: !finished && seconds <= 10
                            ? AppColors.danger
                            : p.textSecondary,
                      ),
                    ),
                  ),
                  team('team_b', l.roomBattleTeamB, b),
                ],
              ),
              const SizedBox(height: 5),
              BattleMeter(
                key: ValueKey(challenge!['id']),
                a: a,
                b: b,
                finished: finished,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class BattleMeter extends StatelessWidget {
  const BattleMeter({
    super.key,
    required this.a,
    required this.b,
    required this.finished,
  });
  final int a, b;
  final bool finished;
  @override
  Widget build(BuildContext context) {
    final win = finished && a != b;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: .5, end: a + b == 0 ? .5 : a / (a + b)),
      duration: gameMotionDuration(context, 460),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => SizedBox(
        height: 12,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: value,
                minHeight: 6,
                color: AppColors.primary,
                backgroundColor: AppColors.danger,
              ),
            ),
            Align(
              alignment: AlignmentDirectional(
                win ? (a > b ? -.54 : .54) : 2 * value - 1,
                0,
              ),
              child: TweenAnimationBuilder<double>(
                key: ValueKey((a, b, finished)),
                tween: Tween(begin: 0, end: 1),
                duration: gameMotionDuration(context, win ? 1450 : 550),
                builder: (context, t, child) => Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    if (t < 1 && (a + b > 0 || !finished))
                      Positioned(
                        width: win ? 114 : 34,
                        height: win ? 60 : 34,
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: PrizeBurst(t, win ? 2 : 1),
                          ),
                        ),
                      ),
                    Transform.scale(scale: 1 + 2 * t * (1 - t), child: child),
                  ],
                ),
                child: Icon(
                  win ? Icons.emoji_events_rounded : Icons.bolt_rounded,
                  size: 12,
                  color: AppColors.gold,
                  shadows: const [Shadow(blurRadius: 3)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChallengeEditor extends StatefulWidget {
  const _ChallengeEditor({required this.room});
  final Room room;
  @override
  State<_ChallengeEditor> createState() => _ChallengeEditorState();
}

class _ChallengeEditorState extends State<_ChallengeEditor> {
  final Map<String, int> teams = {};
  int duration = 180;
  bool busy = false;
  String? error;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * .85,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l.roomBattleTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                CloseButton(
                  onPressed: busy ? null : () => Navigator.pop(context),
                ),
              ],
            ),
            Text(l.roomBattleHelp, style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: duration,
              decoration: InputDecoration(labelText: l.roomBattleDuration),
              items: [
                for (final d in [
                  (60, l.roomBattleDuration1),
                  (180, l.roomBattleDuration3),
                  (300, l.roomBattleDuration5),
                  (600, l.roomBattleDuration10),
                ])
                  DropdownMenuItem(value: d.$1, child: Text(d.$2)),
              ],
              onChanged: busy ? null : (v) => setState(() => duration = v!),
            ),
            Expanded(
              child: ListView(
                children: [
                  for (final user in widget.room.members)
                    ListTile(
                      leading: AvatarCircle(user: user, size: 32),
                      title: Text(
                        user.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Wrap(
                        spacing: 8,
                        children: [
                          for (final team in [
                            (1, l.roomBattleTeamA),
                            (2, l.roomBattleTeamB),
                          ])
                            ChoiceChip(
                              label: Text(team.$2),
                              selected: teams[user.id] == team.$1,
                              onSelected: busy
                                  ? null
                                  : (on) => setState(() {
                                      if (on) {
                                        teams[user.id] = team.$1;
                                      } else {
                                        teams.remove(user.id);
                                      }
                                    }),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            if (error != null)
              Text(error!, style: const TextStyle(color: AppColors.danger)),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: busy
                    ? null
                    : () async {
                        final a = teams.entries
                                .where((e) => e.value == 1)
                                .map((e) => e.key)
                                .toList(),
                            b = teams.entries
                                .where((e) => e.value == 2)
                                .map((e) => e.key)
                                .toList();
                        if (a.isEmpty ||
                            b.isEmpty ||
                            a.length > 5 ||
                            b.length > 5) {
                          setState(() => error = l.roomBattleSelectTeams);
                          return;
                        }
                        setState(() {
                          busy = true;
                          error = null;
                        });
                        try {
                          await AuthScope.of(context).api.post(
                            '/rooms/${widget.room.id}/challenge',
                            body: {
                              'team_a': a,
                              'team_b': b,
                              'duration_seconds': duration,
                            },
                          );
                          if (context.mounted) Navigator.pop(context);
                        } catch (_) {
                          if (mounted) setState(() => error = l.errorNetwork);
                        } finally {
                          if (mounted) setState(() => busy = false);
                        }
                      },
                child: Text(l.roomBattleStart),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
