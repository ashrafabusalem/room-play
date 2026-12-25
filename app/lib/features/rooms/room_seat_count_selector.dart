import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../l10n/gen/app_localizations.dart';
import 'room_seat_layout.dart';

/// Creation and settings share the layouts supported by the server.
class RoomSeatCountSelector extends StatelessWidget {
  const RoomSeatCountSelector({
    super.key,
    required this.value,
    required this.onChanged,
    this.showResizeHint = false,
    this.roomType = 'normal',
  });

  static const choices = [4, 6, 8, 10];
  final int value;
  final ValueChanged<int> onChanged;
  final bool showResizeHint;
  final String roomType;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.roomSeatCount, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) => Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final count in choices.where(
                (count) => roomType != 'courtroom' || count >= 6,
              ))
                SizedBox(
                  width: (constraints.maxWidth - 8) / 2,
                  child: ChoiceChip(
                    key: ValueKey('room-seat-count-$count'),
                    showCheckmark: false,
                    label: SizedBox(
                      width: (constraints.maxWidth - 90) / 2,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          RoomSeatLayoutPreview(
                            count: count,
                            selected: value == count,
                            roomType: roomType,
                          ),
                          const SizedBox(height: 6),
                          Text(l.roomSeatCountOption(count)),
                        ],
                      ),
                    ),
                    selected: value == count,
                    onSelected: (_) => onChanged(count),
                  ),
                ),
            ],
          ),
        ),
        if (showResizeHint) ...[
          const SizedBox(height: 6),
          Text(
            l.roomSeatCountHint,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppPalette.of(context).textSecondary),
          ),
        ],
      ],
    );
  }
}

class RoomSeatLayoutPreview extends StatelessWidget {
  const RoomSeatLayoutPreview({
    super.key,
    required this.count,
    this.selected = false,
    this.roomType = 'normal',
  });
  final int count;
  final bool selected;
  final String roomType;

  @override
  Widget build(BuildContext context) => SizedBox(
    key: ValueKey('seat-layout-preview-$count'),
    height: roomSeatRows(count, type: roomType) > 3
        ? roomSeatRows(count, type: roomType) * 18.0
        : roomSeatRows(count, type: roomType) > 2
        ? 64
        : 48,
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final rowSize in roomSeatRowSizes(count, type: roomType))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (var col = 0; col < rowSize; col++)
                  Icon(
                    Icons.chair_alt_rounded,
                    size: roomType == 'normal' ? 16 : 12,
                    color: selected
                        ? AppPalette.of(context).textPrimary
                        : AppPalette.of(context).textSecondary,
                  ),
              ],
            ),
          ),
      ],
    ),
  );
}
