import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../l10n/gen/app_localizations.dart';
import 'room_theme.dart';

class RoomTypeSelector extends StatelessWidget {
  const RoomTypeSelector({
    super.key,
    required this.value,
    required this.onChanged,
    this.compact = false,
  });
  final String value;
  final ValueChanged<String> onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.roomTypeTitle, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 10),
        if (compact)
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final (type, title) in [
                ('normal', l.roomTypeNormal),
                ('wedding', l.roomTypeWedding),
                ('cinema', l.roomTypeCinema),
                ('courtroom', l.roomTypeCourtroom),
              ])
                ChoiceChip(
                  key: ValueKey('room-type-$type'),
                  label: Text(title),
                  selected: value == type,
                  onSelected: (_) => onChanged(type),
                ),
            ],
          )
        else
          for (final (type, title, body, icon) in [
            (
              'normal',
              l.roomTypeNormal,
              l.roomTypeNormalBody,
              Icons.forum_rounded,
            ),
            (
              'wedding',
              l.roomTypeWedding,
              l.roomTypeWeddingBody,
              Icons.favorite_rounded,
            ),
            (
              'cinema',
              l.roomTypeCinema,
              l.roomTypeCinemaBody,
              Icons.theaters_rounded,
            ),
            (
              'courtroom',
              l.roomTypeCourtroom,
              l.roomTypeCourtroomBody,
              Icons.gavel_rounded,
            ),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: value == type
                    ? AppColors.primary.withValues(alpha: .14)
                    : p.surfaceAlt,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(
                    color: value == type ? AppColors.primary : p.line,
                  ),
                ),
                child: InkWell(
                  key: ValueKey('room-type-$type'),
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => onChanged(type),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 42,
                          height: 42,
                          child: type == 'wedding'
                              ? const WeddingRings()
                              : Icon(
                                  icon,
                                  size: 30,
                                  color: type == 'cinema'
                                      ? AppColors.danger
                                      : AppColors.accent,
                                ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                body,
                                style: TextStyle(
                                  color: p.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          value == type
                              ? Icons.check_circle_rounded
                              : Icons.circle_outlined,
                          color: value == type
                              ? AppColors.primary
                              : p.textTertiary,
                          size: 21,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
      ],
    );
  }
}
