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
import 'package:room_play/features/search/search_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final font in {
      'Inter': 'assets/fonts/Inter-Variable.ttf',
      'Cairo': 'assets/fonts/Cairo-Variable.ttf',
      'MaterialIcons': r'C:\src\flutter\bin\cache\artifacts\material_fonts\materialicons-regular.otf',
    }.entries) {
      final bytes = await File(font.value).readAsBytes();
      await (FontLoader(
        font.key,
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });

  for (final language in ['en', 'ar']) {
    testWidgets('room suggestions preview $language', (t) async {
      t.view.physicalSize = const Size(780, 1688);
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      final api = ApiClient(
        httpClient: MockClient((request) async {
          final body = {
            'data': [
              for (final (id, name) in [
                ('123456', language == 'ar' ? 'غرفة الألعاب' : 'Games room'),
                ('222222', language == 'ar' ? 'غرفة الأصدقاء' : 'Friends room'),
                ('333333', language == 'ar' ? 'غرفة الموسيقى' : 'Music room'),
              ])
                {
                  'id': id,
                  'name': name,
                  'member_count': 4,
                  'members': <Object>[],
                  'seats': <Object>[],
                },
            ],
          };
          return http.Response(
            jsonEncode(body),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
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
            home: const SearchScreen(roomsOnly: true),
          ),
        ),
      );
      await t.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/room_search_$language.png'),
      );
      expect(t.takeException(), isNull);
    });
  }
}
