import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/features/rooms/room_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

import 'room_polish_test.dart' show openPolishedRoom;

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
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('room gift and request ${mode.name} $language', (t) async {
        final server = await openPolishedRoom(t, language, mode: mode);
        final context = t.element(find.byType(MaterialApp));
        final images = t.widgetList<Image>(find.byType(Image)).toList();
        await t.runAsync(() async {
          for (final image in images) {
            if (image.image is AssetImage) {
              await precacheImage(image.image, context);
            }
          }
        });
        await t.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            '../../outputs/v102-room-${mode.name}-$language.png',
          ),
        );
        await t.tap(find.text('Friendly room'));
        await t.pumpAndSettle();
        server.membershipStatus = 'declined';
        server.version++;
        await t.pump(const Duration(seconds: 2));
        await t.pumpAndSettle();
        final l = AppLocalizations.of(t.element(find.byType(RoomScreen)));
        await t.ensureVisible(find.text(l.roomJoinRequestDeclinedBody));
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            '../../outputs/v102-membership-${mode.name}-$language.png',
          ),
        );
        Navigator.of(t.element(find.text(l.roomJoinRequestDeclinedBody))).pop();
        await t.pumpAndSettle();
        await t.tap(find.byKey(const ValueKey('room-open-gifts')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const ValueKey('gift-recipient')));
        await t.pumpAndSettle();
        await t.tap(find.text(l.giftRecipientSelf).last);
        await t.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            '../../outputs/v102-gifts-${mode.name}-$language.png',
          ),
        );
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      });
    }
  }
}
