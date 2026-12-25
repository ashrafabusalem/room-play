import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../l10n/gen/app_localizations.dart';

class RoomBackgroundChoice {
  const RoomBackgroundChoice(this.assetPath);

  final String? assetPath;
  bool get isCustom => assetPath == null;
  String get filename => assetPath!.split('/').last;
}

const roomBackgroundPresets = <String>[
  'assets/room_backgrounds/midnight_lounge.png',
  'assets/room_backgrounds/celestial_sky.png',
  'assets/room_backgrounds/neon_garden.png',
];

Future<RoomBackgroundChoice?> showRoomBackgroundPicker(BuildContext context) {
  final l = AppLocalizations.of(context);
  final names = [
    l.roomBackgroundMidnight,
    l.roomBackgroundCelestial,
    l.roomBackgroundGarden,
  ];
  return showModalBottomSheet<RoomBackgroundChoice>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppPalette.of(context).bgElevated,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.roomBackgroundPresets,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 176,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: roomBackgroundPresets.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, index) => Semantics(
                  button: true,
                  label: names[index],
                  child: InkWell(
                    key: Key('room-background-preset-$index'),
                    onTap: () => Navigator.pop(
                      sheetContext,
                      RoomBackgroundChoice(roomBackgroundPresets[index]),
                    ),
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(
                      width: 105,
                      child: Column(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.asset(
                                roomBackgroundPresets[index],
                                width: 105,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            names[index],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.add_photo_alternate_rounded),
              title: Text(l.roomBackgroundUploadOwn),
              onTap: () =>
                  Navigator.pop(sheetContext, const RoomBackgroundChoice(null)),
            ),
          ],
        ),
      ),
    ),
  );
}
