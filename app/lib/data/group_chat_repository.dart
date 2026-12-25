import 'dart:math';

import '../core/api/api_client.dart';
import 'models.dart';

String groupMessageRequestId() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 15) | 64;
  bytes[8] = (bytes[8] & 63) | 128;
  final hex = bytes.map((n) => n.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

class GroupChatDetails {
  GroupChatDetails(Map<String, dynamic> json)
    : conversation = Conversation.fromJson(
        json['conversation'] as Map<String, dynamic>,
      ),
      isOwner = json['is_owner'] == true,
      ownerId =
          (json['conversation'] as Map<String, dynamic>)['owner_id'] as String?,
      members = (json['members'] as List)
          .map((u) => AppUser.fromJson(u as Map<String, dynamic>))
          .toList();
  final Conversation conversation;
  final bool isOwner;
  final String? ownerId;
  final List<AppUser> members;
}

class GroupChatRepository {
  GroupChatRepository(this.api);
  final ApiClient api;
  Future<Conversation> create(String name, List<String> members) async {
    final json = await api.post(
      '/group-conversations',
      body: {'name': name, 'members': members},
    );
    return Conversation.fromJson(json['conversation'] as Map<String, dynamic>);
  }

  Future<GroupChatDetails> details(String id) async =>
      GroupChatDetails(await api.get('/group-conversations/$id'));
  Future<void> rename(String id, String name) =>
      api.patch('/group-conversations/$id', body: {'name': name});
  Future<void> add(String id, String userId) =>
      api.post('/group-conversations/$id/members/$userId');
  Future<void> remove(String id, String userId) =>
      api.delete('/group-conversations/$id/members/$userId');
}
