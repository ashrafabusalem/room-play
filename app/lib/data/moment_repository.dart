import 'dart:math';

import '../core/api/api_client.dart';
import 'models.dart';

class MomentPost {
  MomentPost._({
    required this.id,
    required this.author,
    required this.caption,
    required this.imageUrl,
    required this.imageUrls,
    required this.createdAt,
    required this.mine,
    required this.liked,
    required this.likes,
    required this.comments,
    required this.friendshipStatus,
    required this.friendRequestDirection,
  });

  MomentPost.fromJson(Map<String, dynamic> j)
    : id = j['id'] as int,
      author = AppUser.fromJson(j['author'] as Map<String, dynamic>),
      caption = j['caption'] as String,
      imageUrl = j['image_url'] as String?,
      imageUrls =
          (j['image_urls'] as List? ??
                  (j['image_url'] == null ? [] : [j['image_url']]))
              .whereType<String>()
              .toList(growable: false),
      createdAt = DateTime.parse(j['created_at'] as String),
      mine = j['is_mine'] == true,
      liked = j['liked'] == true,
      likes = j['likes_count'] as int,
      comments = j['comments_count'] as int,
      friendshipStatus = j['friendship_status'] as String?,
      friendRequestDirection = j['friend_request_direction'] as String?;
  final int id, likes, comments;
  final AppUser author;
  final String caption;
  final String? imageUrl;
  final List<String> imageUrls;
  final DateTime createdAt;
  final bool mine, liked;
  final String? friendshipStatus, friendRequestDirection;

  MomentPost withFriendship(String? status, String? direction) => MomentPost._(
    id: id,
    author: author,
    caption: caption,
    imageUrl: imageUrl,
    imageUrls: imageUrls,
    createdAt: createdAt,
    mine: mine,
    liked: liked,
    likes: likes,
    comments: comments,
    friendshipStatus: status,
    friendRequestDirection: direction,
  );

  MomentPost withLike(bool value) => MomentPost._(
    id: id,
    author: author,
    caption: caption,
    imageUrl: imageUrl,
    imageUrls: imageUrls,
    createdAt: createdAt,
    mine: mine,
    liked: value,
    likes: (likes + (value ? 1 : -1)).clamp(0, 0x7fffffff),
    comments: comments,
    friendshipStatus: friendshipStatus,
    friendRequestDirection: friendRequestDirection,
  );
}

class MomentComment {
  MomentComment.fromJson(Map<String, dynamic> j)
    : id = j['id'] as int,
      author = AppUser.fromJson(j['author'] as Map<String, dynamic>),
      body = j['body'] as String,
      replyTo = j['reply_to'] is Map<String, dynamic>
          ? MomentReply.fromJson(j['reply_to'] as Map<String, dynamic>)
          : null,
      threadRootId =
          j['thread_root_id'] as int? ??
          (j['reply_to'] is Map<String, dynamic>
              ? (j['reply_to'] as Map<String, dynamic>)['id'] as int
              : j['id'] as int),
      mine = j['is_mine'] == true;
  final int id;
  final int threadRootId;
  final AppUser author;
  final String body;
  final MomentReply? replyTo;
  final bool mine;
  bool get isReply => threadRootId != id || replyTo != null;
}

List<MomentComment> threadMomentComments(Iterable<MomentComment> comments) {
  final groups = <int, List<MomentComment>>{};
  for (final comment in comments) {
    groups.putIfAbsent(comment.threadRootId, () => []).add(comment);
  }
  final ordered = groups.values.toList()
    ..sort(
      (a, b) => b
          .map((c) => c.id)
          .reduce(max)
          .compareTo(a.map((c) => c.id).reduce(max)),
    );
  return [
    for (final group in ordered) ...[
      ...group.where((c) => c.id == c.threadRootId),
      ...(group.where((c) => c.id != c.threadRootId).toList()
        ..sort((a, b) => a.id.compareTo(b.id))),
    ],
  ];
}

class MomentReply {
  MomentReply.fromJson(Map<String, dynamic> j)
    : id = j['id'] as int,
      author = AppUser.fromJson(j['author'] as Map<String, dynamic>),
      body = j['body'] as String;
  final int id;
  final AppUser author;
  final String body;
}

class MomentPage<T> {
  const MomentPage(this.items, this.next);
  final List<T> items;
  final int? next;
}

class MomentRepository {
  MomentRepository(this.api);
  final ApiClient api;

  static String requestId() {
    final r = Random.secure();
    final bytes = List.generate(16, (_) => r.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final s = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${s.substring(0, 8)}-${s.substring(8, 12)}-${s.substring(12, 16)}-${s.substring(16, 20)}-${s.substring(20)}';
  }

  Future<MomentPage<MomentPost>> feed(
    String feed, {
    int? before,
    String? userId,
  }) async {
    final j = await api.get(
      '/moments?feed=$feed${before == null ? '' : '&before=$before'}${userId == null ? '' : '&user=${Uri.encodeQueryComponent(userId)}'}',
    );
    return MomentPage(
      (j['posts'] as List).map((v) => MomentPost.fromJson(v)).toList(),
      j['next_cursor'] as int?,
    );
  }

  Future<MomentPost> find(int id) async {
    final j = await api.get('/moments/$id');
    return MomentPost.fromJson(j['post']);
  }

  Future<MomentPost> publish(
    String caption,
    String requestId, {
    List<int>? bytes,
    String? filename,
    List<MultipartUpload> photos = const [],
  }) async {
    final fields = {'caption': caption, 'request_id': requestId};
    final j = photos.isNotEmpty
        ? await api.postMultipartFiles(
            '/moments',
            files: photos,
            fields: fields,
            timeout: const Duration(seconds: 120),
          )
        : bytes == null
        ? await api.post('/moments', body: fields)
        : await api.postMultipart(
            '/moments',
            bytes: bytes,
            filename: filename!,
            field: 'image',
            fields: fields,
            timeout: const Duration(seconds: 120),
          );
    return MomentPost.fromJson(j['post']);
  }

  Future<MomentPost> like(MomentPost p) async {
    final j = p.liked
        ? await api.delete('/moments/${p.id}/like')
        : await api.put('/moments/${p.id}/like');
    return MomentPost.fromJson(j['post']);
  }

  Future<MomentPost> editCaption(int id, String caption) async {
    final j = await api.patch('/moments/$id', body: {'caption': caption});
    return MomentPost.fromJson(j['post']);
  }

  Future<void> delete(int id) async {
    await api.delete('/moments/$id');
  }

  Future<void> report(int id, String reason) async {
    await api.post('/moments/$id/reports', body: {'reason': reason});
  }

  Future<MomentPage<MomentComment>> comments(int id, {int? before}) async {
    final j = await api.get(
      '/moments/$id/comments${before == null ? '' : '?before=$before'}',
    );
    return MomentPage(
      (j['comments'] as List).map((v) => MomentComment.fromJson(v)).toList(),
      j['next_cursor'] as int?,
    );
  }

  Future<MomentComment> comment(
    int id,
    String body,
    String requestId, {
    int? parentId,
  }) async {
    final j = await api.post(
      '/moments/$id/comments',
      body: {'body': body, 'request_id': requestId, 'parent_id': ?parentId},
    );
    return MomentComment.fromJson(j['comment']);
  }

  Future<void> deleteComment(int id, int comment) async {
    await api.delete('/moments/$id/comments/$comment');
  }
}
