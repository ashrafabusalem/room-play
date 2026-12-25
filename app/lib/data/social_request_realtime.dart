import 'package:laravel_reverb/laravel_reverb.dart';

import '../core/api/api_client.dart';
import '../core/api/api_config.dart';

/// Signals only. The app fetches pending requests from the server before
/// showing a dialog, so resolved requests never become stale pop-ups.
class SocialRequestRealtime {
  SocialRequestRealtime({
    required this.api,
    required this.token,
    required this.currentUserId,
  });

  final ApiClient api;
  final String token;
  final String currentUserId;
  Reverb? _client;
  Subscription? _subscription;

  Future<void> listen({
    required void Function() onRelationshipRequest,
    required void Function() onFriendRequest,
  }) async {
    final response = await api.get('/content');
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
    _subscription = client
        .private('user.$currentUserId')
        .listen('.relationship.request', (_) => onRelationshipRequest())
        .listen('.friend.request', (_) => onFriendRequest());
    await client.connect();
  }

  Future<void> dispose() async {
    _subscription?.cancel();
    _client?.dispose();
  }
}
