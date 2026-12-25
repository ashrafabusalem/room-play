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
import 'package:room_play/features/shell/main_shell.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    for (final (family, path) in [
      ('Inter', 'assets/fonts/Inter-Variable.ttf'),
      ('Cairo', 'assets/fonts/Cairo-Variable.ttf'),
      (
        'MaterialIcons',
        'C:/src/flutter/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
      ),
    ]) {
      final bytes = await File(path).readAsBytes();
      await (FontLoader(
        family,
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });

  for (final language in ['ar', 'en']) {
    for (final light in [true, false]) {
      testWidgets(
        'home and daily reward $language ${light ? 'light' : 'dark'}',
        (t) async {
          SharedPreferences.setMockInitialValues({
            'auth_token': 'test',
            'auth_public_id': '123456',
            'auth_name': 'Ashraf',
          });
          final api = ApiClient(
            baseUrl: 'http://test.local',
            httpClient: MockClient((request) async {
              final Object body = switch (request.url.path) {
                '/api/me' => {
                  'user': {
                    'id': '123456',
                    'name': 'Ashraf',
                    'coin_balance': 235,
                  },
                },
                '/api/daily-missions/check_in/claim' => {
                  'awarded_gold': 5,
                  'balance': 240,
                  'streak': 3,
                  'resets_at': DateTime.now()
                      .add(const Duration(days: 1))
                      .toIso8601String(),
                  'missions': [],
                },
                '/api/friends' => {
                  'friends': [
                    {
                      'id': '222222',
                      'name': 'شاكر',
                      'is_online': true,
                      'room_id': '654321',
                    },
                    {'id': '333333', 'name': 'ظافر', 'is_online': true},
                    {'id': '444444', 'name': 'Hany'},
                    {'id': '555555', 'name': 'Nour'},
                  ],
                },
                _ => {'data': [], 'unread_count': 0},
              };
              return http.Response(
                jsonEncode(body),
                200,
                headers: {'content-type': 'application/json; charset=utf-8'},
              );
            }),
          );
          final auth = AuthController(api: api);
          addTearDown(api.close);
          addTearDown(auth.dispose);
          await auth.restore();
          t.view.physicalSize = const Size(320, 720);
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.reset);
          await t.pumpWidget(
            AuthScope(
              controller: auth,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: light ? AppTheme.light : AppTheme.dark,
                locale: Locale(language),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: const MainShell(),
              ),
            ),
          );
          await t.pumpAndSettle();
          final root = find.byType(MaterialApp);
          final l = AppLocalizations.of(t.element(find.byType(MainShell)));
          final style = '$language-${light ? 'light' : 'dark'}';
          await expectLater(
            root,
            matchesGoldenFile('../../outputs/v114-reward-$style.png'),
          );
          await t.tap(find.text(l.dailyLoginRewardDone));
          await t.pumpAndSettle();
          await expectLater(
            root,
            matchesGoldenFile('../../outputs/v114-home-$style.png'),
          );
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox());
        },
      );
    }
  }
}
