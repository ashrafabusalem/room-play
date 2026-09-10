import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/data/board_game_connection.dart';

BoardGameConnection cardFixture({
  void Function(Map<String, dynamic>)? onAction,
}) {
  final session = <String, dynamic>{
    'id': 'cards-test',
    'status': 'active',
    'version': 3,
    'is_host': true,
    'my_index': 0,
    'players': [
      {'id': '1', 'name': 'Alex', 'avatar_url': null},
      {'id': '2', 'name': 'ليان', 'avatar_url': null},
      {'id': '3', 'name': 'Omar', 'avatar_url': null},
    ],
    'state': {
      'hand': [
        {'id': 1, 'color': 'red', 'value': '7'},
        {'id': 2, 'color': 'blue', 'value': 'reverse'},
        {'id': 3, 'color': 'wild', 'value': 'wild'},
        {'id': 4, 'color': 'yellow', 'value': 'draw2'},
      ],
      'top': {'id': 50, 'color': 'red', 'value': '4'},
      'color': 'red',
      'turn': 0,
      'direction': 1,
      'drawn': null,
      'winner': null,
      'counts': [4, 7, 3],
      'legal': [1, 3],
    },
  };
  return BoardGameConnection(
      ApiClient(
        httpClient: MockClient((r) async {
          if (r.method == 'POST') {
            final body = jsonDecode(r.body) as Map<String, dynamic>;
            onAction?.call(body);
            session['version'] = 4;
            final state = session['state'] as Map<String, dynamic>;
            state['turn'] = 1;
            state['legal'] = <int>[];
            if (body['action'] == 'play') {
              final hand = state['hand'] as List;
              state['top'] = hand.firstWhere((c) => c['id'] == body['card']);
              hand.removeWhere((c) => c['id'] == body['card']);
            }
          }
          return http.Response(jsonEncode({'session': session}), 200);
        }),
      ),
      'room-test',
      'cards',
    )
    ..session = session
    ..loading = false;
}
