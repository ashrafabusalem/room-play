import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../l10n/gen/app_localizations.dart';

class DailyLoginRewardDialog extends StatelessWidget {
  const DailyLoginRewardDialog({
    super.key,
    required this.gold,
    required this.streak,
  });

  final int gold;
  final int streak;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final palette = AppPalette.of(context);
    return Dialog(
      backgroundColor: palette.bgElevated,
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 350),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const GoldSymbol(size: 68),
              const SizedBox(height: 16),
              Text(
                l.dailyLoginRewardTitle,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              Text(
                l.dailyLoginRewardAdded(gold),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                l.dailyLoginRewardStreak(streak),
                textAlign: TextAlign.center,
                style: TextStyle(color: palette.textSecondary),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l.dailyLoginRewardDone),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class GoldSymbol extends StatelessWidget {
  const GoldSymbol({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.gold, AppColors.warning],
      ),
      border: Border.all(color: AppColors.gold, width: size * .057),
    ),
    alignment: Alignment.center,
    child: Icon(Icons.diamond_rounded, color: AppColors.bg, size: size * .48),
  );
}
