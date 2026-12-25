import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:room_play/core/api/api_client.dart';

void main() {
  test('new client identifies foreground heartbeat protocol', () async {
    final requests = <http.Request>[];
    final api = ApiClient(httpClient: MockClient((request) async {
      requests.add(request);
      return http.Response('{"ok":true}', 200);
    }));
    addTearDown(api.close);
    await api.get('/me');
    await api.post('/presence/heartbeat');
    expect(requests, hasLength(2));
    for (final request in requests) {
      expect(request.headers['X-RoomPlay-Presence'], 'foreground-v2');
    }
  });
}
