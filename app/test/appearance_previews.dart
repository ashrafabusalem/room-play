import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/features/home/home_screen.dart';
import 'package:room_play/features/messages/messages_screen.dart';
import 'package:room_play/features/moments/moments_screen.dart';
import 'package:room_play/features/profile/profile_screen.dart';
import 'package:room_play/core/theme/appearance_settings_screen.dart';

import 'appearance_and_motion_test.dart' show pumpThemedScreen;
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
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      for (final page in [
        ('home', HomeScreen(onSeeAllGames: () {}, onVoiceRooms: () {})),
        ('messages', const MessagesScreen()),
        ('profile', const ProfileScreen()),
        ('moments', const MomentsScreen()),
        ('appearance', const AppearanceSettingsScreen()),
      ]) {
        testWidgets('${page.$1} ${mode.name} $language', (t) async {
          await pumpThemedScreen(t, page.$2, language, mode: mode);
          final images = t.widgetList<Image>(find.byType(Image)).toList();
          final context = t.element(find.byType(MaterialApp));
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
              '../../outputs/v100-${page.$1}-${mode.name}-$language.png',
            ),
          );
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox());
        });
      }
    }
    testWidgets('room and full panel $language', (t) async {
      await openRefinedRoom(t, language);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../../outputs/v100-room-$language.png'),
      );
      await t.tap(find.byKey(const ValueKey('room-waiting-333333')));
      await t.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../../outputs/v100-room-profile-$language.png'),
      );
      expect(
        find.byKey(const ValueKey('room-profile-view-full')),
        findsNothing,
      );
      await t.pumpWidget(const SizedBox());
    });
  }
}
