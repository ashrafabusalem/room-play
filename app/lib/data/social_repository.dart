import 'package:flutter/foundation.dart';

import '../core/api/api_client.dart';
import 'models.dart';

class FriendRequestItem {
  const FriendRequestItem({required this.id, required this.user});
  final String id;
  final AppUser user;
  factory FriendRequestItem.fromJson(Map<String, dynamic> json) =>
      FriendRequestItem(
        id: json['id'] as String? ?? '',
        user: AppUser.fromJson(json['user'] as Map<String, dynamic>),
      );
}

class RoomInvitationItem {
  const RoomInvitationItem({
    required this.id,
    required this.room,
    required this.inviter,
  });
  final String id;
  final Room room;
  final AppUser inviter;
  factory RoomInvitationItem.fromJson(Map<String, dynamic> json) =>
      RoomInvitationItem(
        id: json['id'] as String? ?? '',
        room: Room.fromJson(json['room'] as Map<String, dynamic>),
        inviter: AppUser.fromJson(json['inviter'] as Map<String, dynamic>),
      );
}

class FriendSuggestion {
  const FriendSuggestion({
    required this.user,
    required this.roomId,
    required this.roomName,
    this.countryCode,
  });
  final AppUser user;
  final String roomId;
  final String roomName;
  final String? countryCode;

  factory FriendSuggestion.fromJson(Map<String, dynamic> json) =>
      FriendSuggestion(
        user: AppUser.fromJson(json),
        roomId: json['room_id'] as String? ?? '',
        roomName: json['room_name'] as String? ?? '',
        countryCode: json['country_code'] as String?,
      );
}

class ProfileRoom {
  const ProfileRoom({required this.id, required this.name, this.imageUrl});
  final String id;
  final String name;
  final String? imageUrl;
  factory ProfileRoom.fromJson(Map<String, dynamic> json) => ProfileRoom(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    imageUrl: json['image_url'] as String?,
  );
}

class ProfileGameStat {
  const ProfileGameStat({required this.game, required this.matchesPlayed});
  final String game;
  final int matchesPlayed;
  factory ProfileGameStat.fromJson(Map<String, dynamic> json) =>
      ProfileGameStat(
        game: json['game'] as String? ?? '',
        matchesPlayed: (json['matches_played'] as num?)?.toInt() ?? 0,
      );
}

class ProfileGift {
  const ProfileGift({
    required this.emoji,
    required this.nameEn,
    required this.nameAr,
    required this.receivedCount,
  });
  final String emoji;
  final String nameEn;
  final String nameAr;
  final int receivedCount;
  factory ProfileGift.fromJson(Map<String, dynamic> json) => ProfileGift(
    emoji: json['emoji'] as String? ?? '🎁',
    nameEn: json['name_en'] as String? ?? '',
    nameAr: json['name_ar'] as String? ?? '',
    receivedCount: (json['received_count'] as num?)?.toInt() ?? 0,
  );
}

class ProfileRelationship {
  const ProfileRelationship({
    required this.id,
    required this.partner,
    required this.type,
    required this.status,
    this.pendingType,
    this.requestedByMe = false,
    this.changeRequestedByMe = false,
  });
  final int id;
  final AppUser partner;
  final String type;
  final String status;
  final String? pendingType;
  final bool requestedByMe;
  final bool changeRequestedByMe;

  factory ProfileRelationship.fromJson(Map<String, dynamic> json) =>
      ProfileRelationship(
        id: (json['id'] as num?)?.toInt() ?? 0,
        partner: AppUser.fromJson(json['partner'] as Map<String, dynamic>),
        type: json['type'] as String? ?? 'dating',
        status: json['status'] as String? ?? 'pending',
        pendingType: json['pending_type'] as String?,
        requestedByMe: json['requested_by_me'] as bool? ?? false,
        changeRequestedByMe: json['change_requested_by_me'] as bool? ?? false,
      );
}

class SocialProfile {
  const SocialProfile({
    required this.id,
    required this.name,
    required this.level,
    required this.followers,
    required this.following,
    this.friends = 0,
    this.bio,
    this.avatarUrl,
    this.avatarFrame,
    this.bannerUrl,
    this.isMe = false,
    this.isFollowing = false,
    this.isBlocked = false,
    this.blockedBy = false,
    this.dmPrivacy = 'everyone',
    this.showOnlineStatus = true,
    this.isOnline = false,
    this.friendshipStatus,
    this.friendRequestDirection,
    this.coinBalance = 0,
    this.activeGame,
    this.countryCode,
    this.joinedAt,
    this.rooms = const [],
    this.gameStats = const [],
    this.gifts = const [],
    this.momentsCount = 0,
    this.relationships = const [],
  });

  final String id;
  final String name;
  final int level;
  final String? bio;
  final String? avatarUrl;
  final String? avatarFrame;
  final String? bannerUrl;
  final int followers;
  final int following;
  final int friends;
  final bool isMe;
  final bool isFollowing;
  final bool isBlocked;
  final bool blockedBy;
  final String dmPrivacy;
  final bool showOnlineStatus;
  final bool isOnline;
  final String? friendshipStatus;
  final String? friendRequestDirection;
  final int coinBalance;
  final ActiveFriendGame? activeGame;
  final String? countryCode;
  final DateTime? joinedAt;
  final List<ProfileRoom> rooms;
  final List<ProfileGameStat> gameStats;
  final List<ProfileGift> gifts;
  final int momentsCount;
  final List<ProfileRelationship> relationships;

  factory SocialProfile.fromJson(Map<String, dynamic> json) => SocialProfile(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    level: (json['level'] as num?)?.toInt() ?? 1,
    bio: json['bio'] as String?,
    avatarUrl: json['avatar_url'] as String?,
    avatarFrame: json['avatar_frame'] as String?,
    bannerUrl: json['banner_url'] as String?,
    followers: (json['followers_count'] as num?)?.toInt() ?? 0,
    following: (json['following_count'] as num?)?.toInt() ?? 0,
    friends: (json['friends_count'] as num?)?.toInt() ?? 0,
    isMe: json['is_me'] as bool? ?? false,
    isFollowing: json['is_following'] as bool? ?? false,
    isBlocked: json['is_blocked'] as bool? ?? false,
    blockedBy: json['blocked_by'] as bool? ?? false,
    dmPrivacy: json['dm_privacy'] as String? ?? 'everyone',
    showOnlineStatus: json['show_online_status'] as bool? ?? true,
    isOnline: json['is_online'] as bool? ?? false,
    friendshipStatus: json['friendship_status'] as String?,
    friendRequestDirection: json['friend_request_direction'] as String?,
    coinBalance: (json['coin_balance'] as num?)?.toInt() ?? 0,
    activeGame: json['active_game'] is Map<String, dynamic>
        ? ActiveFriendGame.fromJson(json['active_game'] as Map<String, dynamic>)
        : null,
    countryCode: json['country_code'] as String?,
    joinedAt: DateTime.tryParse(json['joined_at'] as String? ?? ''),
    rooms: (json['rooms'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ProfileRoom.fromJson)
        .toList(),
    gameStats: (json['game_stats'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ProfileGameStat.fromJson)
        .toList(),
    gifts: (json['gifts'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ProfileGift.fromJson)
        .toList(),
    momentsCount: (json['moments_count'] as num?)?.toInt() ?? 0,
    relationships: (json['relationships'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ProfileRelationship.fromJson)
        .toList(),
  );
}

class ActiveFriendGame {
  const ActiveFriendGame({required this.roomId, required this.game});
  final String roomId;
  final String game;
  factory ActiveFriendGame.fromJson(Map<String, dynamic> json) =>
      ActiveFriendGame(
        roomId: json['room_id'] as String,
        game: json['game'] as String,
      );
}

class ProfileVisitor {
  const ProfileVisitor({required this.user, required this.viewedAt});
  final AppUser user;
  final DateTime viewedAt;
  factory ProfileVisitor.fromJson(Map<String, dynamic> json) => ProfileVisitor(
    user: AppUser.fromJson(json),
    viewedAt: DateTime.parse(json['viewed_at'] as String),
  );
}

class SocialRepository {
  SocialRepository(this._api);
  final ApiClient _api;
  static final _friendshipChanges = ValueNotifier(0);
  static Listenable get friendshipChanges => _friendshipChanges;

  Future<SocialProfile> profile(String id, {bool preview = false}) async {
    final json = await _api.get('/profiles/$id${preview ? '?preview=1' : ''}');
    return SocialProfile.fromJson(json['profile'] as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> updateProfile({
    required String name,
    required String bio,
    required String dmPrivacy,
  }) async {
    final json = await _api.patch(
      '/profile',
      body: {'name': name, 'bio': bio, 'dm_privacy': dmPrivacy},
    );
    return json['user'] as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateAvatar(
    List<int> bytes,
    String filename,
  ) async {
    final json = await _api.postMultipart(
      '/profile/avatar',
      bytes: bytes,
      filename: filename,
      timeout: const Duration(minutes: 2),
    );
    return json['user'] as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateBanner(
    List<int> bytes,
    String filename,
  ) async {
    final json = await _api.postMultipart(
      '/profile/banner',
      bytes: bytes,
      filename: filename,
      field: 'banner',
      timeout: const Duration(minutes: 2),
    );
    return json['user'] as Map<String, dynamic>;
  }

  Future<SocialProfile> follow(String id, bool follow) async {
    final json = follow
        ? await _api.post('/profiles/$id/follow')
        : await _api.delete('/profiles/$id/follow');
    return SocialProfile.fromJson(json['profile'] as Map<String, dynamic>);
  }

  Future<void> requestRelationship(String userId, String type) => _api
      .post('/profiles/$userId/relationships', body: {'type': type})
      .then((_) {});

  Future<List<ProfileRelationship>> pendingRelationships() async {
    final json = await _api.get('/relationships/pending');
    return (json['relationships'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ProfileRelationship.fromJson)
        .toList();
  }

  Future<void> respondRelationship(int id, String action) =>
      _api.patch('/relationships/$id', body: {'action': action}).then((_) {});

  Future<void> block(String id, bool block) => block
      ? _api.post('/profiles/$id/block').then((_) {})
      : _api.delete('/profiles/$id/block').then((_) {});

  Future<List<AppUser>> blockedUsers() =>
      _users('/profile/blocked-users', 'users');

  Future<void> updateOnlinePrivacy(bool value) =>
      _api.patch('/profile', body: {'show_online_status': value}).then((_) {});

  Future<void> updateMessagePrivacy(String value) =>
      _api.patch('/profile', body: {'dm_privacy': value}).then((_) {});

  Future<void> report(String id, String reason, String details) => _api
      .post(
        '/profiles/$id/reports',
        body: {'reason': reason, 'details': details},
      )
      .then((_) {});

  Future<List<AppUser>> friends() => _users('/friends', 'friends');
  Future<List<AppUser>> profileSocial(String id, String kind) =>
      _users('/profiles/$id/social/$kind', 'users');
  Future<List<FriendSuggestion>> suggestions() async {
    final json = await _api.get('/social/suggestions');
    return _suggestedPeople(json);
  }

  Future<List<FriendSuggestion>> peopleSuggestions() async {
    final json = await _api.get('/social/people');
    return _suggestedPeople(json);
  }

  List<FriendSuggestion> _suggestedPeople(Map<String, dynamic> json) {
    return (json['users'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(FriendSuggestion.fromJson)
        .toList(growable: false);
  }

  Future<List<AppUser>> followers() => _users('/social/followers', 'users');
  Future<List<AppUser>> following() => _users('/social/following', 'users');

  Future<void> removeFollower(String userId) =>
      _api.delete('/social/followers/$userId').then((_) {});

  Future<List<ProfileVisitor>> visitors() async {
    final json = await _api.get('/profile/visitors');
    return (json['visitors'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ProfileVisitor.fromJson)
        .toList(growable: false);
  }

  Future<List<FriendRequestItem>> friendRequests() async {
    final json = await _api.get('/friend-requests');
    return (json['requests'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(FriendRequestItem.fromJson)
        .toList();
  }

  Future<void> sendFriendRequest(String userId) =>
      _api.post('/friend-requests/$userId').then((_) {});

  Future<void> respondFriendRequest(String id, bool accept) async {
    await _api.patch('/friend-requests/$id', body: {'accept': accept});
    if (accept) _friendshipChanges.value++;
  }

  Future<void> removeFriend(String userId) async {
    await _api.delete('/friends/$userId');
    _friendshipChanges.value++;
  }

  Future<List<RoomInvitationItem>> roomInvitations() async {
    final json = await _api.get('/room-invitations');
    return (json['invitations'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(RoomInvitationItem.fromJson)
        .toList();
  }

  Future<Room?> respondRoomInvitation(String id, bool accept) async {
    final json = await _api.patch(
      '/room-invitations/$id',
      body: {'accept': accept},
    );
    final room = json['room'];
    return room is Map<String, dynamic> ? Room.fromJson(room) : null;
  }

  Future<void> inviteToRoom(String roomId, String userId) =>
      _api.post('/rooms/$roomId/invitations/$userId').then((_) {});

  Future<List<AppUser>> _users(String path, String key) async {
    final json = await _api.get(path);
    return (json[key] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(AppUser.fromJson)
        .toList();
  }
}
