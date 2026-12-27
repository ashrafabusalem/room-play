import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/games/room_pool_screen.dart';
import 'package:room_play/features/profile/profile_visitors_screen.dart';
import 'package:room_play/features/profile/public_profile_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

void main() {
  testWidgets('profile visitors lists real viewers', (tester) async {
    final api = ApiClient(httpClient: MockClient((request) async {
      return http.Response(jsonEncode({
        'visitors': [
          {
            'id': '222222',
            'name': 'Sara',
            'viewed_at': '2026-09-26T10:00:00Z',
          },
        ],
      }), 200, headers: {'content-type': 'application/json'});
    }));
    final auth = AuthController(api: api);
    addTearDown(auth.dispose);
    await tester.pumpWidget(AuthScope(
      controller: auth,
      child: MaterialApp(
        theme: AppTheme.dark,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const ProfileVisitorsScreen(),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Sara'), findsOneWidget);
  });

  testWidgets('friend can enter an active game as a spectator', (tester) async {
    SharedPreferences.setMockInitialValues({
      'auth_token': 'token',
      'auth_public_id': '111111',
    });
    var joins = 0;
    final api = ApiClient(httpClient: MockClient((request) async {
      Object body = {};
      if (request.url.path == '/api/profiles/222222') {
        body = {'profile': {
          'id': '222222', 'name': 'Sara',
          'friendship_status': 'accepted',
          'active_game': {'room_id': '123456', 'game': 'pool'},
        }};
      } else if (request.url.path == '/api/rooms/123456/join') {
        joins++;
        expect(jsonDecode(request.body)['as_audience'], true);
        body = {'room': {
          'id': '123456', 'name': 'Sara room',
          'host': {'id': '222222', 'name': 'Sara'},
          'members': [
            {'id': '222222', 'name': 'Sara', 'is_host': true},
            {'id': '111111', 'name': 'Me'},
          ],
          'seats': [],
        }};
      } else if (request.url.path == '/api/rooms/123456/board-games/pool') {
        body = {'session': null};
      }
      return http.Response(jsonEncode(body), 200,
          headers: {'content-type': 'application/json'});
    }));
    final auth = AuthController(api: api);
    await auth.restore();
    addTearDown(auth.dispose);
    await tester.pumpWidget(AuthScope(
      controller: auth,
      child: MaterialApp(
        theme: AppTheme.dark,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const PublicProfileScreen(userId: '222222'),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Watch game'),
      120,
      scrollable: find.descendant(
        of: find.byType(PublicProfileScreen),
        matching: find.byType(Scrollable),
      ).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Watch game'), findsOneWidget);
    // Clear of the see-through app bar and the pinned action bar.
    await Scrollable.ensureVisible(
      tester.element(find.text('Watch game')), alignment: .5);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Watch game'));
    await tester.pumpAndSettle();
    expect(joins, 1);
    expect(find.byType(RoomPoolScreen), findsOneWidget);
  });
}
