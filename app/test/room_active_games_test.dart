import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/data/models.dart';
import 'package:room_play/data/room_active_games_repository.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/rooms/room_active_games.dart';
import 'package:room_play/features/rooms/room_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final language in ['en', 'ar']) {
    testWidgets(
      'live games appear in Games panel, not above seats in $language',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        SharedPreferences.setMockInitialValues({
          'auth_token': 'token',
          'auth_public_id': '111111',
          'room_welcome_seen_111111_123456': true,
        });
        const room = <String, dynamic>{
          'id': '123456',
          'name': 'Game room',
          'host': {'id': '111111', 'name': 'Owner', 'is_host': true},
          'member_count': 1,
          'members': [
            {'id': '111111', 'name': 'Owner', 'is_host': true},
          ],
          'seats': [],
        };
        final api = ApiClient(
          httpClient: MockClient((request) async {
            if (request.url.path.endsWith('/active-games')) {
              return http.Response(
                jsonEncode({
                  'games': [
                    {
                      'game': 'pool',
                      'session_id': 'game-1',
                      'status': 'active',
                      'player_count': 2,
                      'is_player': false,
                      'can_join': false,
                    },
                  ],
                }),
                200,
              );
            }
            if (request.url.path.endsWith('/messages')) {
              return http.Response(jsonEncode({'messages': []}), 200);
            }
            if (request.url.path == '/api/favorite-rooms') {
              return http.Response(jsonEncode({'data': []}), 200);
            }
            return http.Response(jsonEncode({'room': room}), 200);
          }),
        );
        final auth = AuthController(api: api);
        await auth.restore();
        addTearDown(auth.dispose);
        await tester.pumpWidget(
          AuthScope(
            controller: auth,
            child: MaterialApp(
              theme: AppTheme.dark,
              locale: Locale(language),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: RoomScreen(
                room: Room.fromJson(room, currentUserId: '111111'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final l = AppLocalizations.of(tester.element(find.byType(RoomScreen)));
        expect(find.byKey(const ValueKey('room-active-games')), findsNothing);
        await tester.tap(find.byKey(const ValueKey('room-tools-button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('room-game-button')));
        await tester.pumpAndSettle();
        expect(find.text(l.roomActiveGamesTitle), findsOneWidget);
        expect(find.byKey(const ValueKey('room-active-games')), findsOneWidget);
        expect(find.text(l.roomGamePlaying(2)), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );

    testWidgets(
      'room game strip offers join, watch and continue in $language',
      (tester) async {
        tester.view.physicalSize = const Size(1400, 850);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        final joined = <String>[];
        final opened = <String>[];
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: RoomActiveGames(
                games: const [
                  RoomActiveGame(
                    game: 'pool',
                    sessionId: '1',
                    status: 'lobby',
                    playerCount: 1,
                    capacity: 2,
                    version: 3,
                    isPlayer: false,
                    canJoin: true,
                  ),
                  RoomActiveGame(
                    game: 'spy',
                    sessionId: '2',
                    status: 'active',
                    playerCount: 3,
                    isPlayer: false,
                    canJoin: false,
                  ),
                  RoomActiveGame(
                    game: 'cards',
                    sessionId: '3',
                    status: 'active',
                    playerCount: 4,
                    isPlayer: true,
                    canJoin: false,
                  ),
                ],
                onJoin: (game) => joined.add(game.game),
                onOpen: (game) => opened.add(game.game),
              ),
            ),
          ),
        );
        await tester.tap(find.byKey(const ValueKey('room-game-pool-action')));
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('room-game-spy-action')));
        await tester.pump();
        await tester.ensureVisible(
          find.byKey(const ValueKey('room-game-cards-action')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('room-game-cards-action')));
        expect(joined, ['pool']);
        expect(opened, ['spy', 'cards']);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
