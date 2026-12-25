import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/data/chat_message_merge.dart';
import 'package:room_play/data/models.dart';

void main() {
  const older = ChatMessage(id: '1', text: 'older');
  const newer = ChatMessage(id: '2', text: 'newer');
  const pending = ChatMessage(text: 'sending');

  test('an old poll cannot erase a just-sent or realtime message', () {
    final merged = mergeChatMessages([older], [older, newer, pending]);
    expect(merged.map((m) => m.text), ['older', 'newer', 'sending']);
    expect(mergeChatMessages([older, newer], merged).length, 3);
  });

  test('HTTP confirmation replaces a pending bubble and a broadcast copy', () {
    final current = [older, pending, newer];
    final result = confirmChatMessage(current, pending, newer);
    expect(result.map((m) => m.text), ['older', 'newer']);
  });
}
