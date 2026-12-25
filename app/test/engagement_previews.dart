import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/features/messages/group_editor_screen.dart';
import 'package:room_play/features/profile/cosmetics_screen.dart';
import 'package:room_play/features/profile/daily_missions_screen.dart';

import 'engagement_test.dart' show pumpEngagement;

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
      for (final (name, screen) in <(String, Widget)>[
        ('missions', const DailyMissionsScreen()),
        ('collection', const CosmeticsScreen()),
        ('new-group', const GroupEditorScreen()),
      ]) {
        testWidgets('$name $language light=$light', (t) async {
          await pumpEngagement(t, screen, language, light: light, width: 390);
          if (name == 'new-group') {
            await t.enterText(
              find.byKey(const ValueKey('group-name')),
              language == 'ar' ? 'أصدقاء اللعب' : 'Game night',
            );
            await t.tap(find.byKey(const ValueKey('group-friend-222222')));
            await t.pumpAndSettle();
          }
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(
              '../../outputs/v105-$name-${light ? 'light' : 'dark'}-$language.png',
            ),
          );
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox());
        });
      }
    }
  }
}
