import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/features/profile/profile_screen.dart';

import 'appearance_and_motion_test.dart' show pumpThemedScreen;
import 'modern_profile_test.dart' show pumpModernPublicProfile;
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
      testWidgets('account ${mode.name} $language', (t) async {
        await pumpThemedScreen(
          t,
          const ProfileScreen(),
          language,
          mode: mode,
          size: const Size(320, 720),
        );
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            '../../outputs/v115-account-${mode.name}-$language.png',
          ),
        );
        await t.tap(find.byKey(const ValueKey('profile-open-details')));
        await t.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            '../../outputs/v115-personal-profile-${mode.name}-$language.png',
          ),
        );
        await t.tap(find.byType(BackButton));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const ValueKey('profile-settings')));
        await t.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            '../../outputs/v115-settings-${mode.name}-$language.png',
          ),
        );
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      });
      testWidgets('public ${mode.name} $language', (t) async {
        await pumpModernPublicProfile(t, language, mode: mode, onGift: () {});
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            '../../outputs/v101-public-${mode.name}-$language.png',
          ),
        );
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      });
    }
    testWidgets('room profile $language', (t) async {
      await openRefinedRoom(t, language);
      await t.tap(find.byKey(const ValueKey('room-waiting-333333')));
      await t.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../../outputs/v101-room-profile-$language.png'),
      );
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }
}
