import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/locale/locale_controller.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/auth/login_screen.dart';
import 'package:room_play/features/profile/achievements_screen.dart';
import 'package:room_play/features/rooms/room_share_link.dart';
import 'package:room_play/features/rooms/room_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';
import 'package:room_play/main.dart';

void main() {
  test('room share links target the public site and parse app routes', () {
    expect(
      RoomShareLink.forRoom('123456'),
      'https://api.roomsplay.com/r/123456',
    );
    expect(RoomShareLink.roomIdFromRoute('/r/123456'), '123456');
    expect(RoomShareLink.roomIdFromRoute('roomplay://open/r/123456'), '123456');
    expect(RoomShareLink.roomIdFromRoute('/r/123'), isNull);
    expect(RoomShareLink.roomIdFromRoute('/r/123456/other'), isNull);
  });

  testWidgets('a shared room route opens the live room for a signed-in user', (
    t,
  ) async {
    t.binding.platformDispatcher.defaultRouteNameTestValue =
        'roomplay://open/r/123456';
    addTearDown(t.binding.platformDispatcher.clearDefaultRouteNameTestValue);
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({
      'auth_token': 'token',
      'auth_public_id': '111111',
      'auth_name': 'Ashraf',
      'room_welcome_seen_111111_123456': true,
    });
    final room = {
      'id': '123456',
      'name': 'Shared room',
      'host': {'id': '111111', 'name': 'Ashraf', 'is_host': true},
      'member_count': 1,
      'members': [
        {'id': '111111', 'name': 'Ashraf', 'is_host': true},
      ],
      'state_version': 1,
      'seats': [
        for (var i = 1; i <= 9; i++) {'position': i, 'user': null},
      ],
    };
    final api = ApiClient(
      httpClient: MockClient((r) async {
        Object body = {'messages': []};
        if (r.url.path == '/api/rooms/123456' || r.url.path.endsWith('/join')) {
          body = {'room': room};
        } else if (r.url.path == '/api/favorite-rooms') {
          body = {'data': []};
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
    final locale = LocaleController();
    await locale.load();
    addTearDown(locale.dispose);
    await t.pumpWidget(
      RoomPlayApp(localeController: locale, authController: auth),
    );
    await t.pumpAndSettle();
    expect(find.byType(RoomScreen), findsOneWidget);
    expect(find.text('Shared room'), findsWidgets);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a shared room route resumes after sign in', (t) async {
    t.binding.platformDispatcher.defaultRouteNameTestValue = '/r/123456';
    addTearDown(t.binding.platformDispatcher.clearDefaultRouteNameTestValue);
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({
      'room_welcome_seen_111111_123456': true,
    });
    final room = {
      'id': '123456',
      'name': 'Friend room',
      'host': {'id': '111111', 'name': 'Ashraf', 'is_host': true},
      'member_count': 1,
      'members': [
        {'id': '111111', 'name': 'Ashraf', 'is_host': true},
      ],
      'state_version': 1,
      'seats': [
        for (var i = 1; i <= 9; i++) {'position': i, 'user': null},
      ],
    };
    final api = ApiClient(
      httpClient: MockClient((r) async {
        Object body = {'messages': []};
        if (r.url.path.endsWith('/login')) {
          body = {
            'token': 'token',
            'user': {
              'id': '111111',
              'name': 'Ashraf',
              'email': 'ashraf@example.com',
              'level': 1,
            },
          };
        } else if (r.url.path == '/api/rooms/123456' ||
            r.url.path.endsWith('/join')) {
          body = {'room': room};
        } else if (r.url.path == '/api/favorite-rooms') {
          body = {'data': []};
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
    final locale = LocaleController();
    await locale.load();
    addTearDown(locale.dispose);
    await t.pumpWidget(
      RoomPlayApp(localeController: locale, authController: auth),
    );
    await t.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    await t.enterText(find.byType(TextFormField).at(0), 'ashraf@example.com');
    await t.enterText(find.byType(TextFormField).at(1), 'correct-horse');
    await t.tap(find.text('Sign In'));
    await t.pumpAndSettle();
    expect(find.byType(RoomScreen), findsOneWidget);
    expect(find.text('Friend room'), findsWidgets);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  for (final language in ['en', 'ar']) {
    testWidgets('achievements show real progress in $language', (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final api = ApiClient(
        httpClient: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'achievements': [
                {
                  'key': 'first_game',
                  'progress': 1,
                  'target': 1,
                  'earned_at': '2026-09-24T12:00:00Z',
                },
                {
                  'key': 'five_games',
                  'progress': 1,
                  'target': 5,
                  'earned_at': null,
                },
                {
                  'key': 'first_room',
                  'progress': 0,
                  'target': 1,
                  'earned_at': null,
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json'},
          ),
        ),
      );
      final auth = AuthController(api: api);
      addTearDown(auth.dispose);
      await t.pumpWidget(
        AuthScope(
          controller: auth,
          child: MaterialApp(
            theme: AppTheme.dark,
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const AchievementsScreen(),
          ),
        ),
      );
      await t.pumpAndSettle();
      final l = AppLocalizations.of(t.element(find.byType(AchievementsScreen)));
      expect(find.text(l.achievementFirstGame), findsOneWidget);
      expect(find.text(l.achievementsEarned), findsOneWidget);
      expect(find.text(l.achievementsProgress(1, 5)), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
