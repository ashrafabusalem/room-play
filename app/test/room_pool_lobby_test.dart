import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/data/models.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/games/room_pool_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

void main() {
  testWidgets('host can choose singles then switch the lobby to doubles', (
    tester,
  ) async {
    Map<String, dynamic>? session;
    int? requestedCount;
    var created = 0;
    final api = ApiClient(
      httpClient: MockClient((request) async {
        if (request.url.path.endsWith('/finish')) {
          session = {...?session, 'status': 'finished', 'version': 1};
          return http.Response(jsonEncode({'session': session}), 200);
        }
        if (request.method == 'POST') {
          requestedCount =
              (jsonDecode(request.body) as Map<String, dynamic>)['player_count']
                  as int;
          created++;
          session = {
            'id': 'match-$created',
            'version': 0,
            'status': 'lobby',
            'players': <dynamic>[],
            'state': {'lobby_player_count': requestedCount},
            'is_host': true,
            'my_index': null,
          };
        }
        return http.Response(
          jsonEncode({'session': session}),
          request.method == 'POST' ? 201 : 200,
        );
      }),
    );
    final auth = AuthController(api: api);
    addTearDown(auth.dispose);
    const room = Room(
      id: 'room-1',
      name: 'Pool room',
      numericId: '1',
      language: 'EN',
      memberCount: 1,
      members: [AppUser(id: 'host', name: 'Host', isMe: true, isHost: true)],
    );
    await tester.pumpWidget(
      AuthScope(
        controller: auth,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const RoomPoolScreen(room: room),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('1 vs 1 · Room match'), findsOneWidget);
    expect(find.text('2 vs 2 · Room match'), findsOneWidget);
    await tester.tap(find.text('Create game'));
    await tester.pump();
    await tester.pump();
    expect(requestedCount, 2);
    expect(find.textContaining('Two players join'), findsOneWidget);
    await tester.tap(find.text('2 vs 2 · Room match'));
    await tester.pump();
    await tester.tap(find.text('Change format'));
    await tester.pump();
    await tester.tap(find.text('Confirm'));
    await tester.pump();
    await tester.pump();
    expect(requestedCount, 4);
    expect(find.textContaining('Four players join'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
