import '../core/api/api_client.dart';
import 'models.dart';

class RoomRepository {
  RoomRepository(this._api, {required this.currentUserId});

  final ApiClient _api;
  final String? currentUserId;

  Future<void> favorite(String id, bool saved) async {
    if (saved) {
      await _api.put('/rooms/$id/favorite');
    } else {
      await _api.delete('/rooms/$id/favorite');
    }
  }

  Future<List<Room>> rooms({
    bool favorites = false,
    bool allPages = false,
  }) async {
    final result = <Room>[];
    var page = 1;
    while (true) {
      final path = favorites ? '/favorite-rooms' : '/rooms';
      final response = await _api.get(page == 1 ? path : '$path?page=$page');
      final raw = response['data'];
      if (raw is! List) throw const FormatException('Missing room list');
      result.addAll(
        raw
            .whereType<Map<String, dynamic>>()
            .map((json) => Room.fromJson(json, currentUserId: currentUserId))
            .toList(growable: false),
      );
      final lastPage = (response['meta'] as Map?)?['last_page'] as int? ?? 1;
      if (!allPages || page >= lastPage) return result;
      page++;
    }
  }

  Future<Room> show(String id) => _room(_api.get('/rooms/$id'));

  Future<Room> create({
    required String name,
    required String language,
    required String tag,
    String description = '',
  }) => _room(
    _api.post(
      '/rooms',
      body: {
        'name': name,
        'language': language,
        'tag': tag,
        'description': description,
      },
    ),
  );

  Future<Room> join(String id) => _room(_api.post('/rooms/$id/join'));
  Future<Room> leave(String id) => _room(_api.delete('/rooms/$id/leave'));
  Future<Room> takeSeat(String id, int position) =>
      _room(_api.put('/rooms/$id/seats/$position'));
  Future<Room> leaveSeat(String id) => _room(_api.delete('/rooms/$id/seat'));
  Future<Room> microphone(String id, {required bool muted}) =>
      _room(_api.patch('/rooms/$id/microphone', body: {'muted': muted}));
  Future<Room> lockSeat(String id, int position, {required bool locked}) =>
      _room(
        _api.patch('/rooms/$id/seats/$position/lock', body: {'locked': locked}),
      );
  Future<Room> removeMember(String id, String userId) =>
      _room(_api.delete('/rooms/$id/members/$userId'));
  Future<Room> banMember(String id, String userId) =>
      _room(_api.post('/rooms/$id/bans/$userId'));
  Future<List<AppUser>> bannedUsers(String id) async {
    final response = await _api.get('/rooms/$id/bans');
    final raw = response['users'];
    if (raw is! List) throw const FormatException('Missing banned users');
    return raw
        .whereType<Map<String, dynamic>>()
        .map(AppUser.fromJson)
        .toList(growable: false);
  }

  Future<void> unban(String id, String userId) async {
    await _api.delete('/rooms/$id/bans/$userId');
  }

  Future<Room> updateSettings(
    String id, {
    required String name,
    required String language,
    required String tag,
    required bool isLocked,
    String? description,
  }) => _room(
    _api.patch(
      '/rooms/$id/settings',
      body: {
        'name': name,
        'language': language,
        'tag': tag,
        'is_locked': isLocked,
        'description': ?description,
      },
    ),
  );
  Future<Room> close(String id) => _room(_api.delete('/rooms/$id'));
  Future<Room> setModerator(String id, String userId, bool moderator) => _room(
    _api.patch('/rooms/$id/moderators/$userId', body: {'moderator': moderator}),
  );

  Future<Room> uploadRoomImage(
    String id,
    List<int> bytes,
    String filename,
    String kind,
  ) => _room(
    _api.postMultipart(
      '/rooms/$id/image',
      bytes: bytes,
      filename: filename,
      field: 'file',
      fields: {'kind': kind},
    ),
  );

  Future<List<ChatMessage>> messages(String id) async {
    final response = await _api.get('/rooms/$id/messages');
    final raw = response['messages'];
    if (raw is! List) throw const FormatException('Missing messages');
    return raw
        .whereType<Map<String, dynamic>>()
        .map((json) => ChatMessage.fromJson(json, currentUserId: currentUserId))
        .toList(growable: false);
  }

  Future<ChatMessage> sendMessage(String id, String text) async {
    final response = await _api.post(
      '/rooms/$id/messages',
      body: {'text': text},
    );
    final raw = response['message'];
    if (raw is! Map<String, dynamic>) {
      throw const FormatException('Missing message');
    }
    return ChatMessage.fromJson(raw, currentUserId: currentUserId);
  }

  Future<RoomRewardStatus> rewardStatus(String id) async =>
      RoomRewardStatus.fromJson(await _api.get('/rooms/$id/reward'));

  Future<RoomRewardStatus> claimReward(String id) async =>
      RoomRewardStatus.fromJson(await _api.post('/rooms/$id/reward'));

  Future<Room> _room(Future<Map<String, dynamic>> request) async {
    final response = await request;
    final raw = response['room'];
    if (raw is! Map<String, dynamic>) {
      throw const FormatException('Missing room');
    }
    return Room.fromJson(raw, currentUserId: currentUserId);
  }
}

class RoomRewardStatus {
  const RoomRewardStatus({
    required this.reward,
    required this.available,
    this.readyAt,
    this.balance,
  });
  final int reward;
  final bool available;
  final DateTime? readyAt;
  final int? balance;
  factory RoomRewardStatus.fromJson(Map<String, dynamic> json) {
    final server = DateTime.tryParse(json['server_time'] as String? ?? '');
    final next = DateTime.tryParse(json['next_claim_at'] as String? ?? '');
    final readyAt = server == null || next == null
        ? null
        : DateTime.now().add(next.difference(server));
    return RoomRewardStatus(
      reward: (json['reward'] as num?)?.toInt() ?? 0,
      available: json['available'] as bool? ?? false,
      readyAt: readyAt,
      balance: (json['balance'] as num?)?.toInt(),
    );
  }
}
