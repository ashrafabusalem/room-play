import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../l10n/gen/app_localizations.dart';

class SeatMicrophoneBadge extends StatelessWidget {
  const SeatMicrophoneBadge({super.key});

  @override
  Widget build(BuildContext context) => PositionedDirectional(
    end: 0,
    bottom: 0,
    child: IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppPalette.of(context).surfaceHigh,
          shape: BoxShape.circle,
        ),
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: Icon(
            Icons.mic_off_rounded,
            color: AppColors.danger,
            size: 12,
            semanticLabel: AppLocalizations.of(context).roomMicrophoneLocked,
          ),
        ),
      ),
    ),
  );
}
