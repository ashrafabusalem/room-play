import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../l10n/gen/app_localizations.dart';

/// Plain immutable models for the UI shell.
///
/// These deliberately have no serialisation logic yet. When the backend lands,
/// add `fromJson`/`toJson` here and swap [MockRepository] for a real one —
/// no screen should need to change.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    this.coins = 0,
    this.level = 1,
    this.verified = false,
    this.micMuted = false,
    this.micLocked = false,
    this.isHost = false,
    this.isModerator = false,
    this.isMe = false,
    this.avatarUrl,
    this.avatarFrame,
    this.isOnline = false,
    this.roomId,
    this.roomName,
    this.friendshipStatus,
    this.friendRequestDirection,
    this.entranceStyle,
    this.entranceId,
  });

  final String id;
  final String name;
  final int coins;
  final int level;
  final bool verified;
  final bool micMuted;
  final bool micLocked;
  final bool isHost;
  final bool isModerator;
  final bool isMe;
  final String? avatarUrl;
  final String? avatarFrame;
  final bool isOnline;
  final String? roomId;
  final String? roomName;
  final String? friendshipStatus;
  final String? friendRequestDirection;
  final String? entranceStyle;
  final String? entranceId;

  AppUser copyWith({int? coins, bool? micMuted}) => AppUser(
    id: id,
    name: name,
    coins: coins ?? this.coins,
    level: level,
    verified: verified,
    micMuted: micMuted ?? this.micMuted,
    micLocked: micLocked,
    isHost: isHost,
    isModerator: isModerator,
    isMe: isMe,
    avatarUrl: avatarUrl,
    avatarFrame: avatarFrame,
    isOnline: isOnline,
    roomId: roomId,
    roomName: roomName,
    friendshipStatus: friendshipStatus,
    friendRequestDirection: friendRequestDirection,
    entranceStyle: entranceStyle,
    entranceId: entranceId,
  );

  factory AppUser.fromJson(
    Map<String, dynamic> json, {
    String? currentUserId,
  }) => AppUser(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    coins: (json['coins'] as num?)?.toInt() ?? 0,
    level: (json['level'] as num?)?.toInt() ?? 1,
    micMuted: json['mic_muted'] as bool? ?? false,
    micLocked: json['mic_locked'] as bool? ?? false,
    isHost: json['is_host'] as bool? ?? false,
    isModerator: json['is_moderator'] as bool? ?? false,
    isMe: json['id'] == currentUserId,
    avatarUrl: json['avatar_url'] as String?,
    avatarFrame: json['avatar_frame'] as String?,
    isOnline: json['is_online'] as bool? ?? false,
    roomId: json['room_id'] as String?,
    roomName: json['room_name'] as String?,
    friendshipStatus: json['friendship_status'] as String?,
    friendRequestDirection: json['friend_request_direction'] as String?,
    entranceStyle: json['entrance_style'] as String?,
    entranceId: json['entrance_id'] as String?,
  );

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  /// Stable per-user avatar gradient, so the same person is always the same
  /// colour without needing an image asset.
  List<Color> get avatarGradient =>
      AppColors.avatarGradients[id.hashCode.abs() %
          AppColors.avatarGradients.length];
}

/// One seat in a voice room. A null [user] means the seat is open.
class Seat {
  const Seat({
    required this.index,
    this.user,
    this.locked = false,
    this.micLocked = false,
    this.reaction,
    this.reservedForId,
    this.reservedForName,
  });

  /// Set when the owner or a moderator stepped away and kept this seat.
  final String? reservedForId;
  final String? reservedForName;
  final int index;
  final AppUser? user;
  final bool locked;
  final bool micLocked;
  final Map<String, dynamic>? reaction;

  bool get isOpen => user == null && !locked;

  Seat copyWith({AppUser? user, bool clearUser = false, bool? locked}) => Seat(
    index: index,
    user: clearUser ? null : (user ?? this.user),
    locked: locked ?? this.locked,
    micLocked: micLocked,
    reservedForId: reservedForId,
    reservedForName: reservedForName,
    reaction: clearUser || (user != null && user.id != this.user?.id)
        ? null
        : reaction,
  );

  factory Seat.fromJson(Map<String, dynamic> json, {String? currentUserId}) {
    final rawUser = json['user'];
    return Seat(
      index: (json['position'] as num?)?.toInt() ?? 0,
      locked: json['is_locked'] as bool? ?? false,
      micLocked: json['mic_locked'] as bool? ?? false,
      reservedForId: (json['reserved_for'] as Map?)?['id'] as String?,
      reservedForName: (json['reserved_for'] as Map?)?['name'] as String?,
      reaction: json['reaction'] as Map<String, dynamic>?,
      user: rawUser is Map<String, dynamic>
          ? AppUser.fromJson({
              ...rawUser,
              'mic_muted': json['mic_muted'] ?? rawUser['mic_muted'],
              'mic_locked': json['mic_locked'] ?? rawUser['mic_locked'],
            }, currentUserId: currentUserId)
          : null,
    );
  }
}

/// A room's level comes from the Gold gifted inside it.
class RoomLevel {
  const RoomLevel({this.number = 1, this.gold = 0, this.from = 0, this.next});

  final int number;
  final int gold;
  final int from;

  /// Total Gold at which the next level starts; null at the top level.
  final int? next;

  double get progress => next == null || next! <= from
      ? 1
      : ((gold - from) / (next! - from)).clamp(0.0, 1.0);

  factory RoomLevel.fromJson(Map<String, dynamic> json) => RoomLevel(
    number: (json['number'] as num?)?.toInt() ?? 1,
    gold: (json['gold'] as num?)?.toInt() ?? 0,
    from: (json['from'] as num?)?.toInt() ?? 0,
    next: (json['next'] as num?)?.toInt(),
  );
}

class Room {
  const Room({
    required this.id,
    required this.name,
    required this.numericId,
    required this.language,
    required this.memberCount,
    required this.members,
    this.groupMemberCount = 0,
    this.groupCapacity = 1000,
    this.isGroupMember = false,
    this.groupJoinRequestPending = false,
    this.groupJoinRequestStatus,
    this.groupInvitationPending = false,
    this.groupJoinRequestCount = 0,
    this.tag = 'Chatting',
    this.seats = const [],
    this.following = false,
    this.isLocked = false,
    this.requiresPin = false,
    this.isClosed = false,
    this.stateVersion = 0,
    this.description,
    this.imageUrl,
    this.backgroundUrl,
    this.hostId,
    this.countryCode,
    this.isFeatured = false,
    this.isLive = false,
    this.music,
    this.roomType = 'normal',
    this.musicRevision = 0,
    this.weddingGroom,
    this.weddingBride,
    this.courtroomRoles = const {},
    this.level,
  });

  final String id;
  final String name;
  final String numericId;
  final String language;
  final int memberCount;
  final int groupMemberCount;
  final int groupCapacity;
  final bool isGroupMember;
  final bool groupJoinRequestPending;
  final String? groupJoinRequestStatus;
  final bool groupInvitationPending;
  final int groupJoinRequestCount;

  /// Small avatar stack shown on the home-screen room rows.
  final List<AppUser> members;
  final String tag;
  final List<Seat> seats;
  final bool following;
  final bool isLocked;
  final bool requiresPin;
  final bool isClosed;
  final int stateVersion;
  final String? description;
  final String? imageUrl;
  final String? backgroundUrl;
  final String? hostId;
  final String? countryCode;
  final bool isFeatured;
  final bool isLive;
  final RoomMusic? music;
  final String roomType;
  final int musicRevision;
  final AppUser? weddingGroom;
  final AppUser? weddingBride;
  final Map<String, AppUser?> courtroomRoles;

  /// Null when the server is older than room levels.
  final RoomLevel? level;

  Room copyWith({
    List<Seat>? seats,
    List<AppUser>? members,
    Room? viewerState,
    RoomMusic? music,
    bool clearMusic = false,
    int? musicRevision,
  }) => Room(
    id: id,
    name: name,
    numericId: numericId,
    language: language,
    memberCount: memberCount,
    groupMemberCount: groupMemberCount,
    groupCapacity: groupCapacity,
    isGroupMember: viewerState?.isGroupMember ?? isGroupMember,
    groupJoinRequestPending:
        viewerState?.groupJoinRequestPending ?? groupJoinRequestPending,
    groupJoinRequestStatus: viewerState != null
        ? viewerState.groupJoinRequestStatus
        : groupJoinRequestStatus,
    groupInvitationPending:
        viewerState?.groupInvitationPending ?? groupInvitationPending,
    groupJoinRequestCount:
        viewerState?.groupJoinRequestCount ?? groupJoinRequestCount,
    members: members ?? this.members,
    tag: tag,
    seats: seats ?? this.seats,
    following: following,
    isLocked: isLocked,
    requiresPin: requiresPin,
    isClosed: isClosed,
    stateVersion: stateVersion,
    description: description,
    imageUrl: imageUrl,
    backgroundUrl: backgroundUrl,
    hostId: hostId,
    countryCode: countryCode,
    isFeatured: isFeatured,
    isLive: isLive,
    music: clearMusic ? null : music ?? this.music,
    roomType: roomType,
    musicRevision: musicRevision ?? this.musicRevision,
    weddingGroom: weddingGroom,
    weddingBride: weddingBride,
    courtroomRoles: courtroomRoles,
    level: level,
  );

  factory Room.fromJson(Map<String, dynamic> json, {String? currentUserId}) {
    final members = (json['members'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((item) => AppUser.fromJson(item, currentUserId: currentUserId))
        .toList(growable: false);
    final seats = (json['seats'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((item) => Seat.fromJson(item, currentUserId: currentUserId))
        .toList(growable: false);
    final id = json['id'] as String? ?? '';
    return Room(
      id: id,
      numericId: id,
      name: json['name'] as String? ?? '',
      language: json['language'] as String? ?? 'EN',
      memberCount: (json['member_count'] as num?)?.toInt() ?? members.length,
      groupMemberCount:
          (json['group_member_count'] as num?)?.toInt() ?? members.length,
      groupCapacity: (json['group_capacity'] as num?)?.toInt() ?? 1000,
      isGroupMember:
          json['is_group_member'] as bool? ??
          members.any((member) => member.isMe),
      groupJoinRequestPending:
          json['group_join_request_pending'] as bool? ?? false,
      groupJoinRequestStatus: json['group_join_request_status'] as String?,
      groupInvitationPending:
          json['group_invitation_pending'] as bool? ?? false,
      groupJoinRequestCount:
          (json['group_join_request_count'] as num?)?.toInt() ?? 0,
      members: members,
      tag: json['tag'] as String? ?? 'chatting',
      roomType: json['room_type'] as String? ?? 'normal',
      level: json['level'] is Map<String, dynamic>
          ? RoomLevel.fromJson(json['level'] as Map<String, dynamic>)
          : null,
      courtroomRoles: (json['courtroom'] as Map<String, dynamic>? ?? const {})
          .map(
            (role, person) => MapEntry(
              role,
              person is Map<String, dynamic>
                  ? AppUser.fromJson(person, currentUserId: currentUserId)
                  : null,
            ),
          ),
      musicRevision:
          (json['music_revision'] as num?)?.toInt() ??
          ((json['music'] as Map?)?['revision'] as num?)?.toInt() ??
          -1,
      weddingGroom: (json['wedding'] as Map?)?['groom'] is Map<String, dynamic>
          ? AppUser.fromJson(
              (json['wedding'] as Map)['groom'] as Map<String, dynamic>,
              currentUserId: currentUserId,
            )
          : null,
      weddingBride: (json['wedding'] as Map?)?['bride'] is Map<String, dynamic>
          ? AppUser.fromJson(
              (json['wedding'] as Map)['bride'] as Map<String, dynamic>,
              currentUserId: currentUserId,
            )
          : null,
      seats: seats,
      isLocked: json['is_locked'] as bool? ?? false,
      requiresPin: json['requires_pin'] as bool? ?? false,
      isClosed: json['is_closed'] as bool? ?? false,
      stateVersion: (json['state_version'] as num?)?.toInt() ?? 0,
      description: json['description'] as String?,
      imageUrl: json['image_url'] as String?,
      backgroundUrl: json['background_url'] as String?,
      hostId: (json['host'] as Map?)?['id']?.toString(),
      countryCode: json['country_code'] as String?,
      isFeatured: json['is_featured'] as bool? ?? false,
      isLive: json['is_live'] as bool? ?? false,
      music: json['music'] is Map<String, dynamic>
          ? RoomMusic.fromJson(json['music'] as Map<String, dynamic>)
          : null,
    );
  }
}

class RoomMusicTrack {
  const RoomMusicTrack({
    required this.id,
    required this.titleEn,
    required this.titleAr,
    required this.url,
    this.artist,
  });

  final int id;
  final String titleEn;
  final String titleAr;
  final String url;
  final String? artist;

  String titleFor(String languageCode) =>
      languageCode == 'ar' ? titleAr : titleEn;

  factory RoomMusicTrack.fromJson(Map<String, dynamic> json) => RoomMusicTrack(
    id: (json['id'] as num).toInt(),
    titleEn: json['title_en'] as String? ?? '',
    titleAr: json['title_ar'] as String? ?? '',
    url: json['url'] as String? ?? '',
    artist: json['artist'] as String?,
  );
}

class RoomMusic {
  const RoomMusic({
    required this.source,
    required this.playing,
    required this.positionMs,
    this.revision = 0,
    required this.changedAtMs,
    required this.serverTimeMs,
    required this.receivedAtMs,
    this.track,
    this.youtubeId,
  });

  final String source;
  final bool playing;
  final int positionMs;
  final int revision;
  final int changedAtMs;
  final int serverTimeMs;
  final int receivedAtMs;
  final RoomMusicTrack? track;
  final String? youtubeId;

  String get identity =>
      source == 'library' ? 'library:${track?.id}' : 'youtube:$youtubeId';

  int currentPositionMs([int? nowMs]) {
    if (!playing) return positionMs;
    final received =
        (nowMs ?? DateTime.now().millisecondsSinceEpoch) - receivedAtMs;
    return positionMs +
        (serverTimeMs - changedAtMs).clamp(0, 86400000) +
        received.clamp(0, 86400000);
  }

  factory RoomMusic.fromJson(Map<String, dynamic> json, {int transitMs = 0}) =>
      RoomMusic(
        source: json['source'] as String? ?? '',
        playing: json['playing'] as bool? ?? false,
        positionMs: (json['position_ms'] as num?)?.toInt() ?? 0,
        revision: (json['revision'] as num?)?.toInt() ?? 0,
        changedAtMs: (json['changed_at_ms'] as num?)?.toInt() ?? 0,
        serverTimeMs:
            ((json['server_time_ms'] as num?)?.toInt() ?? 0) + transitMs,
        receivedAtMs: DateTime.now().millisecondsSinceEpoch,
        track: json['track'] is Map<String, dynamic>
            ? RoomMusicTrack.fromJson(json['track'] as Map<String, dynamic>)
            : null,
        youtubeId: json['youtube_id'] as String?,
      );
}

enum GameCategory { board, card, party, puzzle, action }

extension GameCategoryLabel on GameCategory {
  /// Display name in the active language.
  ///
  /// Game *titles* stay untranslated on purpose — "Ludo" and "UNO" are proper
  /// nouns, and once there is a backend the titles will arrive already
  /// localised. Only the category chrome is translated here.
  String label(AppLocalizations l10n) => switch (this) {
    GameCategory.board => l10n.gameCategoryBoard,
    GameCategory.card => l10n.gameCategoryCard,
    GameCategory.party => l10n.gameCategoryParty,
    GameCategory.puzzle => l10n.gameCategoryPuzzle,
    GameCategory.action => l10n.gameCategoryAction,
  };
}

class Game {
  const Game({
    required this.id,
    required this.name,
    required this.category,
    required this.playersOnline,
    required this.glyph,
    required this.gradient,
    this.isNew = false,
  });

  final String id;
  final String name;
  final GameCategory category;
  final int playersOnline;

  /// Placeholder art. Replace with real icon assets before launch —
  /// see `assets/games/README.md`.
  final String glyph;
  final List<Color> gradient;
  final bool isNew;

  String get playersLabel => formatCount(playersOnline);
}

class ChatMessage {
  const ChatMessage({
    this.id = '',
    this.sender,
    required this.text,
    this.isSystem = false,
    this.giftEmoji,
    this.giftNameEn,
    this.giftNameAr,
    this.giftRecipientName,
    this.giftRecipientId,
    this.giftAnimation,
    this.activity,
    this.effectId,
    this.effectEmoji,
  });

  final AppUser? sender;
  final String id;
  final String text;
  final bool isSystem;
  final String? giftEmoji;
  final String? giftNameEn;
  final String? giftNameAr;
  final String? giftRecipientName;
  final String? giftRecipientId;
  final String? giftAnimation;
  final Map<String, dynamic>? activity;
  final String? effectId;
  final String? effectEmoji;

  bool get isGift => giftEmoji != null;
  bool get isEffect => effectId != null;
  String giftName(String languageCode) =>
      languageCode == 'ar' ? giftNameAr ?? text : giftNameEn ?? text;

  factory ChatMessage.fromJson(
    Map<String, dynamic> json, {
    String? currentUserId,
  }) {
    final rawSender = json['sender'];
    final gift = json['gift'] as Map<String, dynamic>?;
    final effect = json['effect'] as Map<String, dynamic>?;
    return ChatMessage(
      id: json['id']?.toString() ?? '',
      text: json['text'] as String? ?? '',
      isSystem: json['type'] != 'text',
      giftEmoji: gift?['emoji'] as String?,
      giftNameEn: gift?['name_en'] as String?,
      giftNameAr: gift?['name_ar'] as String?,
      giftRecipientName: gift?['recipient_name'] as String?,
      giftRecipientId: gift?['recipient_id']?.toString(),
      giftAnimation: gift?['animation'] as String?,
      activity: json['activity'] as Map<String, dynamic>?,
      effectId: effect?['id'] as String?,
      effectEmoji: effect?['emoji'] as String?,
      sender: rawSender is Map<String, dynamic>
          ? AppUser.fromJson(rawSender, currentUserId: currentUserId)
          : null,
    );
  }
}

class Conversation {
  const Conversation({
    required this.id,
    required this.name,
    required this.preview,
    required this.time,
    this.unread = 0,
    this.dot = false,
    this.verified = false,
    this.isVoiceNote = false,
    this.isGroup = false,
    this.userId,
    this.avatarUrl,
    this.avatarFrame,
  });

  final String id;
  final String name;
  final String preview;
  final String time;

  /// Numeric unread badge. 0 hides it.
  final int unread;

  /// Small blue dot for "unread but uncounted" rows, as in the mockup.
  final bool dot;
  final bool verified;
  final bool isVoiceNote;
  final bool isGroup;
  final String? userId;
  final String? avatarUrl;
  final String? avatarFrame;

  factory Conversation.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>? ?? const {};
    final last = json['last_message'] as Map<String, dynamic>?;
    final created = DateTime.tryParse(last?['created_at'] as String? ?? '');
    return Conversation(
      id: json['id'] as String? ?? '',
      userId: user['id'] as String?,
      isGroup: json['is_group'] == true,
      name: json['name'] as String? ?? user['name'] as String? ?? '',
      avatarUrl: user['avatar_url'] as String?,
      avatarFrame: user['avatar_frame'] as String?,
      preview: last?['text'] as String? ?? '',
      time: created == null
          ? ''
          : '${created.hour.toString().padLeft(2, '0')}:${created.minute.toString().padLeft(2, '0')}',
      unread: (json['unread_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class HeroBanner {
  const HeroBanner({
    this.id,
    required this.title,
    required this.subtitle,
    required this.cta,
    this.imageUrl,
    this.actionType = 'none',
    this.actionValue,
  });

  final String? id;
  final String title;
  final String subtitle;
  final String cta;
  final String? imageUrl;
  final String actionType;
  final String? actionValue;

  factory HeroBanner.fromJson(Map<String, dynamic> json) => HeroBanner(
    id: json['id'] as String?,
    title: json['title'] as String? ?? '',
    subtitle: json['subtitle'] as String? ?? '',
    cta: json['cta'] as String? ?? '',
    imageUrl: json['image_url'] as String?,
    actionType: json['action_type'] as String? ?? 'none',
    actionValue: json['action_value'] as String?,
  );
}

class HomeCategory {
  const HomeCategory({
    required this.label,
    required this.icon,
    required this.color,
  });

  final String label;
  final IconData icon;
  final Color color;
}

/// 12400 -> "12.4K", 1200 -> "1.2K", 680 -> "680".
String formatCount(int n) {
  if (n >= 1000000) {
    final v = n / 1000000;
    return '${v.toStringAsFixed(v >= 10 ? 0 : 1)}M';
  }
  if (n >= 1000) {
    final v = n / 1000;
    return '${v.toStringAsFixed(v >= 10 ? 1 : 1)}K';
  }
  return '$n';
}
