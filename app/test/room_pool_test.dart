import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/data/board_game_connection.dart';
import 'package:room_play/features/games/pool_screen.dart';
import 'package:room_play/features/games/pool_painter.dart';
import 'package:room_play/games/pool_table.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

void main() {
  testWidgets(
    'room pool replays a shot then applies authoritative final positions',
    (t) async {
      t.view.physicalSize = const Size(844, 390);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final initial = {
        'balls': [
          for (final b in PoolTable().balls)
            {
              'number': b.number,
              'x': b.position.dx,
              'y': b.position.dy,
              'pocketed': false,
            },
        ],
        'player': 0,
        'player_count': 4,
        'player_one_group': null,
        'break_shot': true,
        'ball_in_hand': false,
        'foul': null,
        'winner': null,
      };
      final finalState = {
        ...initial,
        'balls': [
          for (final b in PoolTable().balls)
            {
              'number': b.number,
              'x': b.number == 0 ? 333.0 : b.position.dx,
              'y': b.position.dy,
              'pocketed': false,
            },
        ],
        'player': 1,
        'break_shot': false,
        'last_shot_version': 2,
        'last_shot': {
          'before': initial,
          'angle': 0.0,
          'power': .1,
          'spin_x': 0,
          'spin_y': 0,
          'called_pocket': null,
        },
      };
      final c = BoardGameConnection(
        ApiClient(
          httpClient: MockClient(
            (r) async => http.Response(
              jsonEncode({
                'session': {
                  'id': 'm',
                  'version': r.method == 'GET' ? 1 : 2,
                  'status': 'active',
                  'players': [
                    {'id': 'a', 'name': 'Alice'},
                    {'id': 'b', 'name': 'Bob'},
                    {'id': 'c', 'name': 'Carol'},
                    {'id': 'd', 'name': 'Dan'},
                  ],
                  'state': r.method == 'GET' ? initial : finalState,
                  'my_index': 0,
                },
              }),
              200,
            ),
          ),
        ),
        '123456',
        'pool',
      );
      await c.refresh();
      await t.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PoolScreen(platformEffects: false, connection: c),
        ),
      );
      await c.act('action', body: {'action': 'shoot'});
      for (var i = 0; i < 900; i++) {
        await t.pump(const Duration(milliseconds: 16));
      }
      final painter = t
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((w) => w.painter)
          .whereType<PoolActionPainter>()
          .first;
      expect(painter.table.cue.position.dx, 333.0);
      expect(painter.table.rules.player, 1);
      expect(painter.table.rules.playerCount, 4);
      expect(find.text('Alice · Carol'), findsOneWidget);
      expect(find.text('Bob · Dan'), findsOneWidget);
      expect(find.text('Team 1'), findsOneWidget);
      expect(find.text('Team 2'), findsOneWidget);
      expect(find.text("Bob's turn · Watching"), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      c.dispose();
    },
  );
}
