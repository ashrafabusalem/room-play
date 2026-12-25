import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../l10n/gen/app_localizations.dart';

class GameRewardNotice extends StatelessWidget {
  const GameRewardNotice({super.key, this.session});
  final Map<String, dynamic>? session;
  @override
  Widget build(BuildContext context) {
    final reward = session?['reward'] as Map<String, dynamic>?;
    if (reward == null) return const SizedBox.shrink();
    final gold = (reward['gold'] as num?)?.toInt() ?? 0;
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text(
        gold > 0 ? l.gameRewardEarned(gold) : l.gameRewardNotEligible,
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.gold, fontSize: 12),
      ),
    );
  }
}
