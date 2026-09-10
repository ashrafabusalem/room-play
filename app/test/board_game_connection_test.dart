import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/data/board_game_connection.dart';

http.Response response(int version, {String id = 'match'}) => http.Response(
  jsonEncode({
    'session': {
      'id': id,
      'version': version,
      'status': 'active',
      'players': [],
      'state': {},
      'my_index': 0,
    },
  }),
  200,
);
void main() {
  test(
    'late poll cannot replace a confirmed action or a new session',
    () async {
      final delayed = Completer<http.Response>();
      var gets = 0;
      final api = ApiClient(
        httpClient: MockClient((r) async {
          if (r.method == 'POST') return response(3, id: 'new');
          return ++gets == 1 ? response(1) : delayed.future;
        }),
      );
      final connection = BoardGameConnection(api, '123456', 'pool');
      await connection.refresh();
      final poll = connection.refresh();
      await connection.act('create');
      delayed.complete(response(2));
      await poll;
      expect(connection.id, 'new');
      expect(connection.version, 3);
      connection.dispose();
    },
  );
  test(
    'action carries expected version and duplicate tap is suppressed',
    () async {
      final pending = Completer<http.Response>();
      var posts = 0;
      final api = ApiClient(
        httpClient: MockClient((r) async {
          if (r.method == 'GET') return response(4);
          posts++;
          final body = jsonDecode(r.body);
          expect(body['version'], 4);
          expect(body['action'], 'shoot');
          return pending.future;
        }),
      );
      final c = BoardGameConnection(api, '123456', 'pool');
      await c.refresh();
      final one = c.act('action', body: {'action': 'shoot'});
      expect(await c.act('action', body: {'action': 'shoot'}), false);
      pending.complete(response(5));
      expect(await one, true);
      expect(posts, 1);
      expect(c.version, 5);
      c.dispose();
    },
  );
}
