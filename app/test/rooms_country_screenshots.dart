import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/rooms/rooms_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

// Visual QA, intentionally excluded from `flutter test` by filename.
void main() {
  setUpAll(() async {
    for (final (family, path) in [
      ('Inter', 'assets/fonts/Inter-Variable.ttf'),
      ('Cairo', 'assets/fonts/Cairo-Variable.ttf'),
      (
        'MaterialIcons',
        r'C:\src\flutter\bin\cache\artifacts\material_fonts\materialicons-regular.otf',
      ),
      ('Segoe UI Emoji', r'C:\Windows\Fonts\seguiemj.ttf'),
    ]) {
      final bytes = await File(path).readAsBytes();
      await (FontLoader(family)..addFont(
            Future.value(ByteData.view(Uint8List.fromList(bytes).buffer)),
          ))
          .load();
    }
  });

  testWidgets('Arabic country browsing and search sheet', (t) async {
    t.view.physicalSize = const Size(320, 720);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({
      'auth_token': 'token',
      'auth_public_id': '111111',
      'auth_country_code': 'JO',
    });
    final room = {
      'id': '123456',
      'name': 'غرفة الأصدقاء',
      'country_code': 'JO',
      'member_count': 2,
      'is_live': true,
      'host': {'id': '111111', 'name': 'أشرف'},
      'members': <Object>[],
      'seats': <Object>[],
    };
    final api = ApiClient(
      httpClient: MockClient((request) async {
        Object body = {'data': <Object>[]};
        if (request.url.path == '/api/room-countries') {
          body = {
            'countries': [
              {
                'code': 'JO',
                'name_en': 'Jordan',
                'name_ar': 'الأردن',
                'room_count': 1,
              },
              {
                'code': 'AE',
                'name_en': 'United Arab Emirates',
                'name_ar': 'الإمارات العربية المتحدة',
                'room_count': 0,
              },
              {
                'code': 'SA',
                'name_en': 'Saudi Arabia',
                'name_ar': 'السعودية',
                'room_count': 2,
              },
              {
                'code': 'EG',
                'name_en': 'Egypt',
                'name_ar': 'مصر',
                'room_count': 3,
              },
            ],
          };
        } else if (request.url.path == '/api/rooms' &&
            request.url.queryParameters['scope'] == 'mine') {
          body = {
            'data': [room],
          };
        } else if (request.url.path == '/api/rooms' &&
            (request.url.queryParameters['country'] == 'JO' ||
                request.url.queryParameters['scope'] == 'recent')) {
          body = {
            'data': [
              {
                ...room,
                'id': '234567',
                'name': 'غرفة الألعاب',
                'host': {'id': '222222', 'name': 'شاكر'},
              },
            ],
          };
        } else if (request.url.path == '/api/favorite-rooms') {
          body = {'data': <Object>[]};
        }
        return http.Response(
          jsonEncode(body),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    final auth = AuthController(api: api);
    await auth.restore();
    addTearDown(auth.dispose);
    await t.pumpWidget(
      AuthScope(
        controller: auth,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: RoomsScreen()),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('rooms-mine-recent')));
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../outputs/v116-recent-ar.png'),
    );
    await t.tap(find.byKey(const ValueKey('rooms-tab-country')));
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../outputs/v116-country-ar.png'),
    );
    await t.tap(find.byType(OutlinedButton));
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../outputs/v116-country-picker-ar.png'),
    );
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Explore banner leaves room cards visible', (t) async {
    t.view.physicalSize = const Size(780, 1688);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({
      'auth_token': 'token',
      'auth_public_id': '111111',
    });
    final rooms = [
      for (var i = 1; i <= 3; i++)
        {
          'id': '12345$i',
          'name': 'Games room $i',
          'member_count': i + 2,
          'host': {'id': '222222', 'name': 'Host'},
          'members': <Object>[],
          'seats': <Object>[],
        },
    ];
    final api = ApiClient(
      httpClient: MockClient((request) async {
        Object body = {'data': rooms};
        if (request.url.path == '/api/content') {
          body = {
            'room_banners': [
              {
                'id': '1',
                'title': 'Find your next game night',
                'subtitle': 'Join a room and play together',
                'cta': 'Open',
                'action_type': 'rooms',
              },
            ],
          };
        } else if (request.url.path == '/api/favorite-rooms') {
          body = {'data': <Object>[]};
        } else if (request.url.path == '/api/room-countries') {
          body = {'countries': <Object>[]};
        }
        return http.Response(
          jsonEncode(body),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    final auth = AuthController(api: api);
    await auth.restore();
    addTearDown(auth.dispose);
    await t.pumpWidget(
      AuthScope(
        controller: auth,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: RoomsScreen()),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Explore'));
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/rooms_explore_en.png'),
    );
    expect(t.takeException(), isNull);
  });
}
