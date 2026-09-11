import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/games/games_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

void main() {
  for (final language in ['en', 'ar']) {
    testWidgets('catalog search and pending game are honest in $language', (
      t,
    ) async {
      await t.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const GamesScreen(),
        ),
      );
      await t.pumpAndSettle();
      final l = AppLocalizations.of(t.element(find.byType(GamesScreen)));
      await t.enterText(find.byType(TextField), 'Color Clash');
      await t.pumpAndSettle();
      expect(find.text(l.catalogPending), findsOneWidget);
      expect(find.text(l.catalogCreate), findsNothing);
      expect(find.text(l.catalogJoin), findsNothing);
      await t.enterText(find.byType(TextField), 'nothing-matches');
      await t.pumpAndSettle();
      expect(find.text(l.catalogNoResults), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
  testWidgets(
    'create shows owned rooms even when host is not a member; browsing never joins',
    (t) async {
      SharedPreferences.setMockInitialValues({
        'auth_public_id': 'me',
        'auth_token': 'token',
      });
      final requests = <http.Request>[];
      final api = ApiClient(
        httpClient: MockClient((r) async {
          requests.add(r);
          final page = r.url.queryParameters['page'];
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'id': page == null ? 'other' : 'mine',
                  'name': page == null ? 'Other room' : 'My room',
                  'host': {'id': page == null ? 'someone' : 'me'},
                  'members': [],
                  'seats': [],
                  'member_count': 3,
                },
              ],
              'meta': {'last_page': 2},
            }),
            200,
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
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const GameRoomPicker(game: CatalogGame.pool, create: true),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('My room'), findsOneWidget);
      expect(find.text('Other room'), findsNothing);
      expect(find.text('3 people in room'), findsOneWidget);
      expect(requests.length, 2);
      expect(requests.every((r) => r.method == 'GET'), isTrue);
    },
  );
}
