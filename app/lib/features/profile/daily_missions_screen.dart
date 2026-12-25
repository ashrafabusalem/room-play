import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../data/engagement_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../auth/auth_controller.dart';
import 'cosmetics_screen.dart';

class DailyMissionsScreen extends StatefulWidget {
  const DailyMissionsScreen({super.key});
  @override
  State<DailyMissionsScreen> createState() => _DailyMissionsScreenState();
}

class _DailyMissionsScreenState extends State<DailyMissionsScreen> {
  DailyMissionFeed? _feed;
  EngagementRepository? _repository;
  bool _error = false;
  String? _claiming;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_repository != null) return;
    final auth = AuthScope.of(context);
    _repository = EngagementRepository(auth.api, userId: auth.publicId);
    _load();
  }

  Future<void> _load() async {
    try {
      final feed = await _repository!.missions();
      if (mounted) {
        setState(() {
          _feed = feed;
          _error = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = true);
    }
  }

  Future<void> _claim(DailyMission mission) async {
    if (_claiming != null) return;
    setState(() => _claiming = mission.key);
    try {
      final feed = await _repository!.claim(mission.key);
      if (!mounted) return;
      setState(() => _feed = feed);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).dailyRewardClaimed),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).errorNetwork)),
        );
      }
    } finally {
      if (mounted) setState(() => _claiming = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final feed = _feed;
    return Scaffold(
      appBar: AppBar(title: Text(l.dailyTitle)),
      body: feed == null && !_error
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (_error) ...[
                    Text(l.errorNetwork),
                    TextButton(
                      onPressed: _load,
                      child: Text(l.engagementRetry),
                    ),
                  ],
                  if (feed != null) ...[
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: AppColors.heroGradient,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.local_fire_department_rounded,
                            color: AppColors.gold,
                            size: 36,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '${feed.streak}',
                            style: const TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            l.dailyStreak,
                            style: const TextStyle(color: Colors.white),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            l.dailySubtitle,
                            style: const TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    for (final mission in feed.missions) ...[
                      Container(
                        key: ValueKey('mission-${mission.key}'),
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: p.surfaceAlt,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  mission.key == 'check_in'
                                      ? Icons.calendar_month_rounded
                                      : Icons.sports_esports_rounded,
                                  color: AppColors.accent,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    switch (mission.key) {
                                      'check_in' => l.dailyCheckIn,
                                      'play_game' => l.dailyPlayGame,
                                      _ => l.dailyPlayThree,
                                    },
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.stars_rounded,
                                  color: AppColors.gold,
                                  size: 20,
                                ),
                                Text(' ${mission.gold}'),
                              ],
                            ),
                            const SizedBox(height: 16),
                            LinearProgressIndicator(
                              value: mission.target == 0
                                  ? 0
                                  : mission.progress / mission.target,
                              borderRadius: BorderRadius.circular(8),
                              minHeight: 6,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${mission.progress} / ${mission.target}',
                                    textDirection: TextDirection.ltr,
                                    style: TextStyle(color: p.textSecondary),
                                  ),
                                ),
                                FilledButton(
                                  key: ValueKey('claim-${mission.key}'),
                                  onPressed: mission.ready && _claiming == null
                                      ? () => _claim(mission)
                                      : null,
                                  child: _claiming == mission.key
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : Text(
                                          mission.claimed
                                              ? l.dailyClaimed
                                              : mission.ready
                                              ? l.dailyClaim
                                              : l.dailyInProgress,
                                        ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (feed.missions.isEmpty) Text(l.dailyEmpty),
                    const SizedBox(height: 8),
                    Text(
                      '${l.dailyReset}: ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(feed.resetsAt.toLocal()), alwaysUse24HourFormat: true)}',
                      style: TextStyle(color: p.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l.dailyRules,
                      style: TextStyle(color: p.textSecondary, fontSize: 12),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const CosmeticsScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.auto_awesome_rounded),
                      label: Text(l.cosmeticsTitle),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
