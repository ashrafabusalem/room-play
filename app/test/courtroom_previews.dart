import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'room_experience_test.dart' show pumpExperience;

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
      for (final type in ['courtroom']) {
        testWidgets('$type $language light=$light', (t) async {
          await pumpExperience(t, language, type, owner: true, light: light);
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(
              '../../outputs/v110-$type-${light ? 'light' : 'dark'}-$language.png',
            ),
          );
          await t.tap(find.byKey(const ValueKey('courtroom-manage')));
          await t.pumpAndSettle();
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(
              '../../outputs/v110-courtroom-roles-${light ? 'light' : 'dark'}-$language.png',
            ),
          );
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox());
        });
      }
    }
  }
}
