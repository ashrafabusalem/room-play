import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../data/achievement_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../widgets/raised_action_button.dart';
import '../auth/auth_controller.dart';

class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  List<Achievement>? _items;
  bool _loading = false;
  bool _failed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_items == null && !_loading && !_failed) _load();
  }

  Future<void> _load() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final items = await AchievementRepository(AuthScope.of(context).api)
          .load();
      if (mounted) setState(() => _items = items);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.profileAchievements)),
      body: _failed && _items == null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l.achievementsLoadFailed),
                  const SizedBox(height: 16),
                  RaisedActionButton(
                    onPressed: _load,
                    child: Text(l.roomLinkRetry),
                  ),
                ],
              ),
            )
          : _items == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 32),
                children: [
                  Text(
                    l.achievementsIntro,
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(color: AppPalette.of(context).textSecondary),
                  ),
                  const SizedBox(height: 20),
                  for (final item in _items!) ...[
                    _AchievementCard(item: item),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
    );
  }
}

class _AchievementCard extends StatelessWidget {
  const _AchievementCard({required this.item});
  final Achievement item;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (title, hint, icon) = switch (item.key) {
      'first_game' => (
        l.achievementFirstGame,
        l.achievementFirstGameHint,
        Icons.sports_esports_rounded,
      ),
      'five_games' => (
        l.achievementFiveGames,
        l.achievementFiveGamesHint,
        Icons.stars_rounded,
      ),
      'first_room' => (
        l.achievementFirstRoom,
        l.achievementFirstRoomHint,
        Icons.meeting_room_rounded,
      ),
      'three_rooms' => (
        l.achievementThreeRooms,
        l.achievementThreeRoomsHint,
        Icons.home_work_rounded,
      ),
      'first_friend' => (
        l.achievementFirstFriend,
        l.achievementFirstFriendHint,
        Icons.person_add_alt_1_rounded,
      ),
      'five_friends' => (
        l.achievementFiveFriends,
        l.achievementFiveFriendsHint,
        Icons.groups_rounded,
      ),
      _ => ('', '', Icons.emoji_events_rounded),
    };
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppPalette.of(context).bgElevated,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppPalette.of(context).line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: item.earned
                      ? AppColors.primary.withValues(alpha: .25)
                      : AppPalette.of(context).surfaceHigh,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  icon,
                  color: item.earned
                      ? AppColors.gold
                      : AppPalette.of(context).textSecondary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 3),
                    Text(
                      hint,
                      style: TextStyle(
                        color: AppPalette.of(context).textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (item.earned)
                Icon(Icons.verified_rounded, color: AppColors.gold),
            ],
          ),
          const SizedBox(height: 16),
          LinearProgressIndicator(
            value: item.earned
                ? 1
                : (item.progress / item.target).clamp(0.0, 1.0),
            color: AppColors.primary,
            backgroundColor: AppPalette.of(context).surfaceHigh,
            borderRadius: BorderRadius.circular(6),
            minHeight: 7,
          ),
          const SizedBox(height: 8),
          Text(
            item.earned
                ? l.achievementsEarned
                : l.achievementsProgress(item.progress, item.target),
            style: TextStyle(color: AppPalette.of(context).textSecondary),
          ),
        ],
      ),
    );
  }
}
