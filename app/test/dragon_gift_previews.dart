import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/features/rooms/room_dragon_effect.dart';
import 'package:room_play/features/rooms/room_screen.dart';

import 'room_polish_test.dart' show openPolishedRoom;
import 'dragon_gift_test.dart' show DragonRoomServer, flushDragonFrame;

Future<void> advanceDragon(WidgetTester tester, int milliseconds) async {
  var remaining = milliseconds;
  while (remaining > 0) {
    final step = remaining < 34 ? remaining : 34;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(Duration(milliseconds: step));
    remaining -= step;
  }
}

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
      testWidgets('3D dragon flight and breath ${mode.name} $language', (
        t,
      ) async {
        final server = DragonRoomServer()..balance = 1000;
        await openPolishedRoom(t, language, mode: mode, fixture: server);
        final context = t.element(find.byType(RoomScreen));
        final images = t.widgetList<Image>(find.byType(Image)).toList();
        await t.runAsync(() async {
          for (final image in images) {
            if (image.image is AssetImage) {
              await precacheImage(image.image, context);
            }
          }
          await RoomDragonEffect.warmUp(context);
        });
        server.deliver = true;
        await t.pump(const Duration(seconds: 2));
        await t.pump();
        await flushDragonFrame(t);
        await advanceDragon(t, 1200);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            '../../outputs/v123-dragon-entry-${mode.name}-$language.png',
          ),
        );
        await advanceDragon(t, 1200);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            '../../outputs/v123-dragon-turn-${mode.name}-$language.png',
          ),
        );
        await advanceDragon(t, 1000);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            '../../outputs/v123-dragon-face-${mode.name}-$language.png',
          ),
        );
        await advanceDragon(t, 2200);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            '../../outputs/v123-dragon-fire-${mode.name}-$language.png',
          ),
        );
        await t.pump(const Duration(milliseconds: 3500));
        await t.pump();
        await t.tap(find.byKey(const ValueKey('room-open-gifts')));
        await t.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            '../../outputs/v123-dragon-catalogue-${mode.name}-$language.png',
          ),
        );
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      });
    }
  }
}
