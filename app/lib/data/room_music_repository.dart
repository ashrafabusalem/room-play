import '../core/api/api_client.dart';
import 'models.dart';

class RoomMusicRepository {
  const RoomMusicRepository(this.api, {required this.currentUserId});

  final ApiClient api;
  final String? currentUserId;

  Future<List<RoomMusicTrack>> tracks({String? roomId}) async {
    final response = await api.get(
      roomId == null
          ? '/music-tracks'
          : '/music-tracks?room_id=${Uri.encodeQueryComponent(roomId)}',
    );
    return (response['tracks'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(RoomMusicTrack.fromJson)
        .toList(growable: false);
  }

  Future<RoomMusicUpload> uploadSong(
    String roomId, {
    required List<int> bytes,
    required String filename,
    required String title,
    String? artist,
  }) async {
    final response = await api.postMultipart(
      '/rooms/$roomId/music-uploads',
      bytes: bytes,
      filename: filename,
      field: 'file',
      fields: {
        'title': title,
        if (artist?.isNotEmpty == true) 'artist': artist!,
      },
      timeout: const Duration(minutes: 3),
    );
    return RoomMusicUpload.fromJson(response['upload'] as Map<String, dynamic>);
  }

  Future<List<RoomMusicUpload>> uploads(String roomId) async {
    final response = await api.get('/rooms/$roomId/music-uploads');
    return (response['uploads'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(RoomMusicUpload.fromJson)
        .toList();
  }

  Future<Room> startTrack(String roomId, int trackId) => _room(
    api.put(
      '/rooms/$roomId/music',
      body: {'source': 'library', 'track_id': trackId},
    ),
  );

  Future<Room> startYoutube(String roomId, String url) => _room(
    api.put(
      '/rooms/$roomId/music',
      body: {'source': 'youtube', 'youtube_url': url},
    ),
  );

  Future<Room> control(
    String roomId,
    String action, {
    int? positionMs,
    int? expectedRevision,
  }) => _room(
    api.patch(
      '/rooms/$roomId/music',
      body: {
        'action': action,
        'position_ms': ?positionMs,
        'expected_revision': ?expectedRevision,
      },
    ),
  );

  Future<Room> _room(Future<Map<String, dynamic>> response) async {
    final raw = (await response)['room'];
    if (raw is! Map<String, dynamic>) {
      throw const FormatException('Missing room');
    }
    return Room.fromJson(raw, currentUserId: currentUserId);
  }

  Future<RoomMusicSnapshot> snapshot(String roomId) async {
    final watch = Stopwatch()..start();
    final json = await api.get('/rooms/$roomId/music');
    final transit = (watch.elapsedMilliseconds ~/ 2).clamp(0, 2000);
    final raw = json['music'];
    return RoomMusicSnapshot(
      revision: (json['music_revision'] as num?)?.toInt() ?? 0,
      music: raw is Map<String, dynamic>
          ? RoomMusic.fromJson(raw, transitMs: transit)
          : null,
    );
  }
}

class RoomMusicUpload {
  const RoomMusicUpload({
    required this.id,
    required this.title,
    required this.status,
    this.errorCode,
    this.track,
  });
  final String id, title, status;
  final String? errorCode;
  final RoomMusicTrack? track;
  factory RoomMusicUpload.fromJson(Map<String, dynamic> json) =>
      RoomMusicUpload(
        id: json['id'] as String,
        title: json['title'] as String,
        status: json['status'] as String,
        errorCode: json['error_code'] as String?,
        track: json['track'] is Map<String, dynamic>
            ? RoomMusicTrack.fromJson(json['track'] as Map<String, dynamic>)
            : null,
      );
}

class RoomMusicSnapshot {
  const RoomMusicSnapshot({required this.revision, required this.music});
  final int revision;
  final RoomMusic? music;
}

/// Returns the neighboring approved track, wrapping at either end.
/// A single-track library has no meaningful skip action.
int? adjacentRoomMusicTrackId(
  List<RoomMusicTrack> tracks,
  int currentId, {
  required bool next,
}) {
  if (tracks.length < 2) return null;
  final index = tracks.indexWhere((track) => track.id == currentId);
  if (index < 0) return null;
  final neighbor = (index + (next ? 1 : -1) + tracks.length) % tracks.length;
  return tracks[neighbor].id;
}
