import '../core/api/api_client.dart';

class RoomActiveGame {
  const RoomActiveGame({
    required this.game,
    required this.sessionId,
    required this.status,
    required this.playerCount,
    required this.isPlayer,
    required this.canJoin,
    this.version,
    this.capacity,
  });

  final String game, sessionId, status;
  final int playerCount;
  final int? version, capacity;
  final bool isPlayer, canJoin;

  bool get isBoardGame => game == 'pool' || game == 'ludo' || game == 'cards';

  factory RoomActiveGame.fromJson(Map<String, dynamic> json) => RoomActiveGame(
    game: json['game'] as String? ?? '',
    sessionId: json['session_id'] as String? ?? '',
    status: json['status'] as String? ?? '',
    playerCount: (json['player_count'] as num?)?.toInt() ?? 0,
    capacity: (json['capacity'] as num?)?.toInt(),
    version: (json['version'] as num?)?.toInt(),
    isPlayer: json['is_player'] == true,
    canJoin: json['can_join'] == true,
  );
}

class RoomActiveGamesRepository {
  const RoomActiveGamesRepository(this.api);

  final ApiClient api;

  Future<List<RoomActiveGame>> list(String roomId) async {
    final response = await api.get('/rooms/$roomId/active-games');
    return (response['games'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(RoomActiveGame.fromJson)
        .toList(growable: false);
  }

  Future<void> join(RoomActiveGame game) async {
    if (!game.isBoardGame || !game.canJoin || game.version == null) {
      throw StateError('Game lobby is not joinable');
    }
    await api.post(
      '/board-game-sessions/${game.sessionId}/join',
      body: {'version': game.version},
    );
  }
}
