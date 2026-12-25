import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/moments/moments_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final font in {
      'Inter': 'assets/fonts/Inter-Variable.ttf',
      'Cairo': 'assets/fonts/Cairo-Variable.ttf',
      'Segoe UI Emoji': r'C:\Windows\Fonts\seguiemj.ttf',
      'MaterialIcons': r'C:\src\flutter\bin\cache\artifacts\material_fonts\materialicons-regular.otf',
    }.entries) {
      final bytes = await File(font.value).readAsBytes();
      await (FontLoader(
        font.key,
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });
  for (final language in ['en', 'ar']) {
    testWidgets('moments preview $language', (t) async {
      t.view.physicalSize = const Size(390 * 2, 844 * 2);
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      final api = ApiClient(
        httpClient: MockClient(
          (r) async => http.Response(
            jsonEncode({
              'posts': [
                {
                  'id': 1,
                  'author': {'id': '123456', 'name': 'Ashraf أشرف'},
                  'caption': language == 'ar'
                      ? 'ليلة ألعاب جميلة مع الأصدقاء! ما لعبتكم المفضلة؟'
                      : 'A great games night with friends! What is your favourite game?',
                  'created_at': '2026-09-21T10:00:00Z',
                  'is_mine': true,
                  'liked': true,
                  'likes_count': 12,
                  'comments_count': 3,
                },
                {
                  'id': 2,
                  'author': {'id': '123457', 'name': 'Sara سارة'},
                  'caption': language == 'ar'
                      ? 'أهلاً بالجميع في روم بلاي ✨'
                      : 'Hello everyone in Room Play ✨',
                  'created_at': '2026-09-21T09:00:00Z',
                  'is_mine': false,
                  'liked': false,
                  'likes_count': 6,
                  'comments_count': 1,
                },
              ],
              'next_cursor': null,
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          ),
        ),
      );
      final auth = AuthController(api: api);
      addTearDown(auth.dispose);
      await t.pumpWidget(
        AuthScope(
          controller: auth,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.dark,
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const MomentsScreen(),
          ),
        ),
      );
      await t.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/moments_$language.png'),
      );
      await t.tap(
        find.byTooltip(
          AppLocalizations.of(t.element(find.byType(MomentsScreen))).momentsNew,
        ),
      );
      await t.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/moments_compose_$language.png'),
      );
      expect(t.takeException(), isNull);
    });
  }
}
