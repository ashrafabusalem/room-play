import 'models.dart';

/// A poll may have started before a send or a realtime event. Keep locally
/// confirmed newer messages and unsent bubbles until the server catches up.
List<ChatMessage> mergeChatMessages(
  List<ChatMessage> fetched,
  List<ChatMessage> current,
) {
  final ids = fetched
      .map((message) => message.id)
      .where((id) => id.isNotEmpty)
      .toSet();
  final latest = fetched.fold<int>(0, (value, message) {
    final id = int.tryParse(message.id) ?? 0;
    return id > value ? id : value;
  });
  return [
    ...fetched,
    for (final message in current)
      if (message.id.isEmpty ||
          (!ids.contains(message.id) &&
              (latest == 0 || (int.tryParse(message.id) ?? 0) > latest)))
        message,
  ];
}

/// Reverb can deliver our own message before its HTTP response arrives.
List<ChatMessage> confirmChatMessage(
  List<ChatMessage> current,
  ChatMessage pending,
  ChatMessage confirmed,
) {
  var replaced = false;
  final result = <ChatMessage>[];
  for (final message in current) {
    if (identical(message, pending)) {
      result.add(confirmed);
      replaced = true;
    } else if (confirmed.id.isEmpty || message.id != confirmed.id) {
      result.add(message);
    }
  }
  if (!replaced) result.add(confirmed);
  return result;
}
