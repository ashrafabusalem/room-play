import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/features/rooms/room_seat_count_selector.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

import 'room_refinements_test.dart' show openRefinedRoom;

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
    testWidgets('refined room previews $language', (t) async {
      await openRefinedRoom(t, language);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../../outputs/room-v99-$language.png'),
      );
      await t.tap(find.byKey(const ValueKey('room-chat-filter')));
      await t.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../../outputs/room-filter-v99-$language.png'),
      );
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('room-waiting-333333')));
      await t.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../../outputs/room-profile-v99-$language.png'),
      );
      await t.pumpWidget(const SizedBox());
    });
  }
  testWidgets('seat layout selection preview', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        debugShowCheckedModeBanner: false,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: RoomSeatCountSelector(value: 10, onChanged: (_) {}),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../outputs/room-layouts-v99.png'),
    );
  });
}
