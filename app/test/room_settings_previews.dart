import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'room_settings_test.dart' show openSettings;

import 'package:room_play/features/rooms/room_settings_sheet.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

void main() {
  setUpAll(() async {
    for (final font in [
      ('Inter', 'Inter-Variable.ttf'),
      ('Cairo', 'Cairo-Variable.ttf'),
    ]) {
      final data = await File('assets/fonts/${font.$2}').readAsBytes();
      await (FontLoader(
        font.$1,
      )..addFont(Future.value(ByteData.sublistView(data)))).load();
    }
    final icons = await File(
      r'C:\src\flutter\bin\cache\artifacts\material_fonts\materialicons-regular.otf',
    ).readAsBytes();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(Future.value(ByteData.sublistView(icons)))).load();
  });
  for (final language in ['en', 'ar']) {
    for (final light in [false, true]) {
      testWidgets('settings $language light=$light', (t) async {
        await openSettings(t, language: language, light: light, width: 390);
        final l = AppLocalizations.of(
          t.element(find.byType(RoomSettingsSheet)),
        );
        for (final tab in ['details', 'layout', 'access']) {
          await t.tap(find.byKey(ValueKey('room-settings-tab-$tab')));
          await t.pumpAndSettle();
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(
              '../../outputs/v111-settings-$tab-${light ? 'light' : 'dark'}-$language.png',
            ),
          );
        }
        await t.tap(find.byKey(const ValueKey('room-settings-tab-details')));
        await t.pumpAndSettle();
        await t.scrollUntilVisible(
          find.text(l.roomChooseBackground),
          250,
          scrollable: find
              .descendant(
                of: find.byKey(const PageStorageKey('room-settings-details')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await t.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            '../../outputs/v111-settings-art-${light ? 'light' : 'dark'}-$language.png',
          ),
        );
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      });
    }
  }
}
