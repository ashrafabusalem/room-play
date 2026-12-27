import '../core/api/api_client.dart';

import 'package:flutter/foundation.dart';

import 'models.dart';
import 'room_country.dart';

class RoomRestriction {
  const RoomRestriction({required this.user, this.expiresAt});
  final AppUser user;
  final DateTime? expiresAt;
}

typedef RoomSpeakerInvitation = ({String token, String invitedBy});

class RoomRepository {
  /// Confirmed local membership changes also update room cards behind the route.
  static final membershipChanges = ValueNotifier<Room?>(null);
  static final groupMembershipChanges = ValueNotifier<Room?>(null);
  static final roomLikeChanges =
      ValueNotifier<({String userId, String roomId, bool liked})?>(null);
  RoomRepository(this._api, {required this.currentUserId});

  final Map<String, int> chatAfterId = {};
  final ApiClient _api;
  final String? currentUserId;

  Future<void> favorite(String id, bool saved) async {
    if (saved) {
      await _api.put('/rooms/$id/favorite');
    } else {
      await _api.delete('/rooms/$id/favorite');
    }
    final userId = currentUserId;
    if (userId != null) {
      roomLikeChanges.value = (userId: userId, roomId: id, liked: saved);
    }
  }

  Future<List<AppUser>> favoriteUsers(String id) async {
    final response = await _api.get('/rooms/$id/followers');
    return (response['users'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(AppUser.fromJson)
        .toList(growable: false);
  }

  Future<List<Room>> rooms({
    bool favorites = false,
    bool allPages = false,
    String? scope,
    String? filter,
    String? country,
  }) async {
    final result = <Room>[];
    var page = 1;
    while (true) {
      final path = favorites ? '/favorite-rooms' : '/rooms';
      final query = <String, String>{
        if (scope != null && !favorites) 'scope': scope,
        if (filter != null && !favorites) 'filter': filter,
        if (country != null && !favorites) 'country': country,
        if (page > 1) 'page': '$page',
      };
      final response = await _api.get(
        query.isEmpty ? path : '$path?${Uri(queryParameters: query).query}',
      );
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

  Future<({Room room, RoomSpeakerInvitation? invitation})> roomState(
    String id,
  ) async {
    final result = await _api.get('/rooms/$id');
    final room = await _room(Future.value(result));
    final raw = result['speaker_invitation'];
    final invitation =
        raw is Map && raw['token'] is String && raw['invited_by'] is String
        ? (
            token: raw['token'] as String,
            invitedBy: raw['invited_by'] as String,
          )
        : null;
    return (room: room, invitation: invitation);
  }

  Future<void> inviteSpeaker(String id, String userId) async {
    await _api.post('/rooms/$id/speaker-invitations/$userId');
  }

  Future<Room> respondToSpeakerInvitation(
    String id,
    String token,
    bool accept,
  ) => _room(
    _api.patch(
      '/rooms/$id/speaker-invitations/$token',
      body: {'accept': accept},
    ),
  );

  Future<List<RoomCountry>> countries() async {
    final response = await _api.get('/room-countries');
    final raw = response['countries'];
    if (raw is! List) throw const FormatException('Missing country list');
    return raw
        .whereType<Map<String, dynamic>>()
        .map(RoomCountry.fromJson)
        .toList(growable: false);
  }

  Future<List<RoomCountry>> countryCatalog() async {
    final response = await _api.get('/room-country-catalog');
    final raw = response['countries'];
    if (raw is! List) throw const FormatException('Missing country list');
    return raw
        .whereType<Map<String, dynamic>>()
        .map(RoomCountry.fromJson)
        .toList(growable: false);
  }

  Future<Room> create({
    required String name,
    required String language,
    required String tag,
    String description = '',
    String? countryCode,
    int seatCount = 10,
    String roomType = 'normal',
  }) => _room(
    _api.post(
      '/rooms',
      body: {
        'name': name,
        'language': language,
        'tag': tag,
        'description': description,
        'country_code': ?countryCode,
        'seat_count': seatCount,
        'room_type': roomType,
      },
    ),
  );

  Future<Room> join(
    String id, {
    bool asAudience = false,
    String? pin,
    String? entranceStyle,
  }) async {
    final room = await _room(
      _api.post(
        '/rooms/$id/join',
        body: {
          'as_audience': asAudience,
          'pin': ?pin,
          'entrance_style': ?entranceStyle,
        },
      ),
    );
    membershipChanges.value = room;
    return room;
  }

  Future<Room> leave(String id) async {
    final room = await _room(_api.delete('/rooms/$id/leave'));
    membershipChanges.value = room;
    return room;
  }

  Future<Room> joinGroup(String id) async {
    final room = await _room(_api.post('/rooms/$id/group-membership'));
    groupMembershipChanges.value = room;
    return room;
  }

  Future<List<AppUser>> groupRequests(String id) async {
    final response = await _api.get('/rooms/$id/group-requests');
    return (response['users'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((json) => AppUser.fromJson(json, currentUserId: currentUserId))
        .toList(growable: false);
  }

  Future<void> respondGroupRequest(String id, String userId, bool accept) =>
      _api
          .patch('/rooms/$id/group-requests/$userId', body: {'accept': accept})
          .then((_) {});

  Future<Room> grantGroupMembership(String id, String userId) async {
    final room = await _room(_api.post('/rooms/$id/group-members/$userId'));
    groupMembershipChanges.value = room;
    return room;
  }

  Future<List<RoomMembershipInvitation>> membershipInvitations() async {
    final response = await _api.get('/room-membership-invitations');
    return (response['invitations'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(RoomMembershipInvitation.fromJson)
        .toList(growable: false);
  }

  Future<Room> respondMembershipInvitation(String id, bool accept) async {
    final room = await _room(
      _api.patch('/rooms/$id/group-invitation', body: {'accept': accept}),
    );
    groupMembershipChanges.value = room;
    return room;
  }

  Future<Room> leaveGroup(String id) async {
    final room = await _room(_api.delete('/rooms/$id/group-membership'));
    membershipChanges.value = room;
    groupMembershipChanges.value = room;
    return room;
  }

  Future<List<AppUser>> groupMembers(String id) async {
    final response = await _api.get('/rooms/$id/group-members');
    final raw = response['members'];
    if (raw is! List) throw const FormatException('Missing group members');
    return raw
        .whereType<Map<String, dynamic>>()
        .map((json) => AppUser.fromJson(json, currentUserId: currentUserId))
        .toList(growable: false);
  }

  Future<Room> takeSeat(String id, int position) =>
      _room(_api.put('/rooms/$id/seats/$position'));
  Future<Room> leaveSeat(String id, {bool reserve = false}) =>
      _room(_api.delete('/rooms/$id/seat${reserve ? '?reserve=1' : ''}'));
  Future<Room> microphone(String id, {required bool muted}) =>
      _room(_api.patch('/rooms/$id/microphone', body: {'muted': muted}));
  Future<Room> lockSeat(String id, int position, {required bool locked}) =>
      _room(
        _api.patch('/rooms/$id/seats/$position/lock', body: {'locked': locked}),
      );
  Future<Room> lockSeatMicrophone(
    String id,
    int position, {
    required bool locked,
  }) => _room(
    _api.patch(
      '/rooms/$id/seats/$position/microphone-lock',
      body: {'locked': locked},
    ),
  );
  Future<Room> muteSeat(String id, int position) =>
      _room(_api.patch('/rooms/$id/seats/$position/mute'));
  Future<Room> lockMicrophone(
    String id,
    String userId, {
    required bool locked,
  }) => _room(
    _api.patch(
      '/rooms/$id/members/$userId/microphone-lock',
      body: {'locked': locked},
    ),
  );
  Future<Room> removeFromSeat(String id, String userId) =>
      _room(_api.delete('/rooms/$id/members/$userId/seat'));
  Future<Room> removeMember(
    String id,
    String userId, {
    int durationMinutes = 1440,
  }) => _room(
    _api.delete('/rooms/$id/members/$userId?duration_minutes=$durationMinutes'),
  );
  Future<Room> banMember(
    String id,
    String userId, {
    int? durationMinutes,
    bool permanent = false,
  }) => _room(
    _api.post(
      '/rooms/$id/bans/$userId',
      body: {
        'duration_minutes': ?durationMinutes,
        if (permanent) 'permanent': true,
      },
    ),
  );
  Future<List<RoomRestriction>> bannedUsers(String id) async {
    final response = await _api.get('/rooms/$id/bans');
    final raw = response['users'];
    if (raw is! List) throw const FormatException('Missing banned users');
    return raw
        .whereType<Map<String, dynamic>>()
        .map(
          (json) => RoomRestriction(
            user: AppUser.fromJson(json),
            expiresAt: DateTime.tryParse(json['expires_at']?.toString() ?? ''),
          ),
        )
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
    String? countryCode,
    int? seatCount,
    String? roomType,
  }) => _room(
    _api.patch(
      '/rooms/$id/settings',
      body: {
        'name': name,
        'language': language,
        'tag': tag,
        'is_locked': isLocked,
        'description': ?description,
        'country_code': countryCode,
        'seat_count': ?seatCount,
        'room_type': ?roomType,
      },
    ),
  );
  Future<Room> updatePin(String id, {String? pin}) =>
      _room(_api.patch('/rooms/$id/pin', body: {'pin': pin}));
  Future<RoomPinDetails> pinDetails(String id) async {
    final data = await _api.get('/rooms/$id/pin');
    return RoomPinDetails(
      pin: data['pin'] as String?,
      requiresPin: data['requires_pin'] as bool? ?? false,
      needsReset: data['needs_reset'] as bool? ?? false,
    );
  }

  Future<Room> weddingRoles(String id, {String? groomId, String? brideId}) =>
      _room(
        _api.patch(
          '/rooms/$id/wedding',
          body: {'groom_id': groomId, 'bride_id': brideId},
        ),
      );
  Future<Room> courtroomRoles(String id, Map<String, String?> roles) =>
      _room(_api.patch('/rooms/$id/courtroom', body: {'roles': roles}));
  Future<Room> close(String id) async {
    final room = await _room(_api.delete('/rooms/$id'));
    membershipChanges.value = room;
    return room;
  }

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
    final after = chatAfterId[id];
    final response = await _api.get(
      '/rooms/$id/messages${after == null ? '' : '?after_id=$after'}',
    );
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

  Future<Room> react(String id, String emoji) =>
      _room(_api.post('/rooms/$id/seat-reaction', body: {'emoji': emoji}));

  Future<ChatMessage> sendEffect(String id, String effect) async {
    final response = await _api.post(
      '/rooms/$id/effects',
      body: {'effect': effect},
    );
    final raw = response['message'];
    if (raw is! Map<String, dynamic>) {
      throw const FormatException('Missing effect message');
    }
    return ChatMessage.fromJson(raw, currentUserId: currentUserId);
  }

  Future<RoomRewardStatus> rewardStatus(String id) async =>
      RoomRewardStatus.fromJson(await _api.get('/rooms/$id/reward'));

  Future<RoomRewardStatus> claimReward(String id) async =>
      RoomRewardStatus.fromJson(await _api.post('/rooms/$id/reward'));

  Future<Room> _room(Future<Map<String, dynamic>> request) async {
    final response = await request;
    final raw = response['room'] ?? response['data'];
    if (raw is! Map<String, dynamic>) {
      throw const FormatException('Missing room');
    }
    if (response['chat_after_id'] is num) {
      chatAfterId[raw['id'] as String] = (response['chat_after_id'] as num)
          .toInt();
    }
    return Room.fromJson(raw, currentUserId: currentUserId);
  }
}

class RoomMembershipInvitation {
  const RoomMembershipInvitation({
    required this.id,
    required this.roomId,
    required this.roomName,
    required this.inviterName,
    required this.revision,
  });
  final String id;
  final String roomId;
  final String roomName;
  final String inviterName;
  final String revision;

  factory RoomMembershipInvitation.fromJson(Map<String, dynamic> json) =>
      RoomMembershipInvitation(
        id: json['id'].toString(),
        roomId: json['room_id'].toString(),
        roomName: json['room_name'] as String? ?? '',
        inviterName: json['inviter_name'] as String? ?? '',
        revision: json['updated_at']?.toString() ?? '',
      );
}

class RoomPinDetails {
  const RoomPinDetails({
    required this.pin,
    required this.requiresPin,
    required this.needsReset,
  });
  final String? pin;
  final bool requiresPin;
  final bool needsReset;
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
