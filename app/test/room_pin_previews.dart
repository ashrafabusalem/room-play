import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/data/room_repository.dart';
import 'package:room_play/features/rooms/room_pin_dialog.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

void main() {
  setUpAll(() async {
    for (final font in [
      ('Inter', 'Inter-Variable.ttf'),
      ('Cairo', 'Cairo-Variable.ttf'),
    ]) {
      final bytes = await File('assets/fonts/${font.$2}').readAsBytes();
      await (FontLoader(
        font.$1,
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
    final icons = await File(
      r'C:\src\flutter\bin\cache\artifacts\material_fonts\materialicons-regular.otf',
    ).readAsBytes();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(Future.value(ByteData.sublistView(icons)))).load();
  });
  for (final language in ['en', 'ar']) {
    for (final dark in [false, true]) {
      testWidgets('room PIN small-screen preview $language dark=$dark', (
        t,
      ) async {
        t.view.physicalSize = const Size(320, 640);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        var legacy = false;
        await t.pumpWidget(
          MaterialApp(
            locale: Locale(language),
            theme: dark ? AppTheme.dark : AppTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showRoomPinDialog(
                    context,
                    management: true,
                    protected: true,
                    loadCurrentPin: () async => RoomPinDetails(
                      pin: legacy ? null : '012345',
                      requiresPin: true,
                      needsReset: legacy,
                    ),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );
        await t.tap(find.text('Open'));
        await t.pumpAndSettle();
        final l = AppLocalizations.of(t.element(find.byType(AlertDialog)));
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            '../../outputs/v109-pin-${dark ? 'dark' : 'light'}-$language.png',
          ),
        );
        expect(t.takeException(), isNull);
        await t.tap(find.text(l.commonCancel));
        await t.pumpAndSettle();
        legacy = true;
        await t.tap(find.text('Open'));
        await t.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            '../../outputs/v109-pin-legacy-${dark ? 'dark' : 'light'}-$language.png',
          ),
        );
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      });
    }
  }
}
