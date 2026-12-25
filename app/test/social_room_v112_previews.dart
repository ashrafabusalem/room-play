import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/features/profile/privacy_safety_screen.dart';
import 'package:room_play/features/profile/social_hub_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

import 'social_privacy_v112_test.dart' show openSocialV112;
import 'room_polish_test.dart' show openPolishedRoom;
import 'room_social_v112_test.dart' show SocialRoomServer;

void main() {
  setUpAll(() async {
    for (final font in [
      ('Inter', 'assets/fonts/Inter-Variable.ttf'),
      ('Cairo', 'assets/fonts/Cairo-Variable.ttf'),
      (
        'MaterialIcons',
        r'C:\src\flutter\bin\cache\artifacts\material_fonts\materialicons-regular.otf',
      ),
    ]) {
      final bytes = await File(font.$2).readAsBytes();
      await (FontLoader(
        font.$1,
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });
  for (final language in ['en', 'ar']) {
    for (final light in [false, true]) {
      testWidgets('v112 social and room $language $light', (t) async {
        final suffix = '${light ? 'light' : 'dark'}-$language';
        await openSocialV112(t, language, light, const SocialHubScreen());
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../../outputs/v112-friends-$suffix.png'),
        );
        await t.pumpWidget(const SizedBox());
        await openSocialV112(
          t,
          language,
          light,
          const PrivacySafetyScreen(messagePrivacy: 'everyone'),
        );
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../../outputs/v112-privacy-$suffix.png'),
        );
        await t.pumpWidget(const SizedBox());
        final server = SocialRoomServer();
        server.challenge = {
          'id': '1',
          'active': true,
          'remaining_ms': 150000,
          'score_a': 50,
          'score_b': 120,
          'team_a': [server.people[1]],
          'team_b': [server.people[2]],
        };
        await openPolishedRoom(
          t,
          language,
          manager: true,
          mode: light ? ThemeMode.light : ThemeMode.dark,
          fixture: server,
        );
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../../outputs/v112-room-$suffix.png'),
        );
        final l = AppLocalizations.of(t.element(find.byType(Scaffold).first));
        await t.tap(find.text(l.roomCelebrationsTitle));
        await t.pumpAndSettle();
        await t.tap(find.byIcon(Icons.auto_awesome));
        await t.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../../outputs/v112-effects-$suffix.png'),
        );
        await t.pumpWidget(const SizedBox());
      });
    }
  }
}
