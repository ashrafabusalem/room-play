import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:room_play/features/rooms/room_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

import 'room_polish_test.dart' show PolishRoomServer, openPolishedRoom;

class SocialRoomServer extends PolishRoomServer {
  Map<String, dynamic>? challenge;
  Map<String, dynamic>? started;
  bool get sample => false;
  @override
  Future<http.Response> respond(http.Request r) async {
    if (r.url.path.endsWith('/challenge')) {
      requests.add(r);
      if (r.method == 'POST') {
        started = jsonDecode(r.body) as Map<String, dynamic>;
        challenge = {
          'id': '1',
          'active': true,
          'remaining_ms': 180000,
          'score_a': 10,
          'score_b': 20,
          'team_a': [people[1]],
          'team_b': [people[2]],
        };
      }
      if (r.method == 'DELETE') {
        challenge = {...challenge!, 'active': false, 'remaining_ms': 0};
      }
      return http.Response(
        jsonEncode({'challenge': challenge}),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    if (r.url.path.endsWith('/join')) {
      final response = await super.respond(r);
      return http.Response(
        jsonEncode({...jsonDecode(response.body) as Map, 'chat_after_id': 100}),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }
    if (r.url.path.endsWith('/messages') && r.method == 'GET') {
      requests.add(r);
      return http.Response(
        jsonEncode({
          'messages': [
            {
              'id': r.url.queryParameters['after_id'] == '100' ? '101' : '99',
              'sender': people.last,
              'text': r.url.queryParameters['after_id'] == '100'
                  ? 'New conversation'
                  : 'Historical message',
            },
          ],
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }
    return super.respond(r);
  }
}

void main() {
  for (final language in ['en', 'ar']) {
    testWidgets(
      'room uses entry cursor and starts and stops two-team challenge $language',
      (t) async {
        final server = SocialRoomServer();
        await openPolishedRoom(t, language, manager: true, fixture: server);
        final l = AppLocalizations.of(t.element(find.byType(RoomScreen)));
        expect(find.text('Historical message'), findsNothing);
        expect(find.text('New conversation'), findsOneWidget);
        expect(
          server.requests.where(
            (r) =>
                r.url.path.endsWith('/messages') &&
                r.url.queryParameters['after_id'] == '100',
          ),
          isNotEmpty,
        );
        await t.tap(find.byTooltip(l.roomControlMore));
        await t.pumpAndSettle();
        await t.tap(find.text(l.roomBattleTitle));
        await t.pumpAndSettle();
        final first = find.widgetWithText(ChoiceChip, l.roomBattleTeamA).first;
        await t.tap(first);
        await t.pumpAndSettle();
        final second = find.widgetWithText(ChoiceChip, l.roomBattleTeamB).at(1);
        await t.tap(second);
        await t.pumpAndSettle();
        await t.tap(find.text(l.roomBattleStart));
        await t.pumpAndSettle();
        expect(server.started?['team_a'], ['111111']);
        expect(server.started?['team_b'], ['222222']);
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        await t.tap(find.byType(LinearProgressIndicator));
        await t.pumpAndSettle();
        await t.tap(find.widgetWithText(FilledButton, l.roomBattleStop));
        await t.pumpAndSettle();
        expect(
          server.requests.any(
            (r) =>
                r.method == 'DELETE' &&
                r.url.queryParameters['challenge_id'] == '1',
          ),
          isTrue,
        );
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );
  }
}
