import 'package:laravel_reverb/laravel_reverb.dart';

import '../core/api/api_client.dart';
import '../core/api/api_config.dart';
import 'models.dart';

class DirectMessageRealtime {
  DirectMessageRealtime({required this.token, required this.currentUserId});

  final String token;
  final String currentUserId;
  Reverb? _client;
  Subscription? _subscription;

  Future<void> listen(
    String conversationId,
    void Function(ChatMessage message) onMessage, {
    bool isGroup = false,
  }) async {
    final api = ApiClient();
    Map<String, dynamic> response;
    try {
      response = await api.get('/content');
    } finally {
      api.close();
    }
    final config = response['realtime'];
    if (config is! Map<String, dynamic>) return;
    final key = config['key'] as String?;
    final host = config['host'] as String?;
    if (key == null || key.isEmpty || host == null || host.isEmpty) return;

    final client = Reverb(
      host: host,
      port: (config['port'] as num?)?.toInt() ?? 443,
      appKey: key,
      useTls: config['scheme'] == 'https',
      authEndpoint: ApiConfig.broadcastingAuthUrl,
      authHeaders: () async => {
        'Authorization': 'Bearer $token',
        'X-RoomPlay-Presence': 'foreground-v2',
      },
    );
    _client = client;
    _subscription = client.private('user.$currentUserId').listen(
      isGroup ? '.group.message' : '.direct.message',
      (data) {
        if (data['conversation_id']?.toString() != conversationId) return;
        final raw = data['message'];
        if (raw is Map<String, dynamic>) {
          onMessage(ChatMessage.fromJson(raw, currentUserId: currentUserId));
        }
      },
    );
    await client.connect();
  }

  Future<void> dispose() async {
    _subscription?.cancel();
    _client?.dispose();
  }
}
