import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/data/models.dart';
import 'package:room_play/features/rooms/room_spectacle.dart';
import 'package:room_play/features/rooms/room_challenge_bar.dart';

void main() {
  test('gift chains respect recipient IDs, timeouts, duplicates and tiers', () {
    final combos = GiftCombos();
    final now = DateTime.utc(2026);
    ChatMessage gift(int i, [String to = '1']) => ChatMessage.fromJson({
      'id': i,
      'type': 'gift',
      'gift': {
        'recipient_id': to,
        'recipient_name': 'Sam',
        'emoji': '🌹',
        'name_en': 'rose',
      },
    });
    for (int i = 1; i <= 50; i++) {
      expect(combos.record(gift(i), now), i);
      expect(combos.record(gift(i), now), 0);
      expect(
        GiftCombos.tier(i),
        i < 5
            ? 0
            : i < 10
            ? 1
            : i < 50
            ? 2
            : 3,
      );
    }
    expect(combos.record(gift(51, '2'), now), 1);
    expect(combos.record(gift(52), now.add(const Duration(seconds: 7))), 1);
  });
  testWidgets('PK animates a lead change, trophy and draw in RTL', (t) async {
    Future<void> show(int b, bool finished) => t.pumpWidget(
      Directionality(
        textDirection: TextDirection.rtl,
        child: Center(
          child: BattleMeter(a: 10, b: b, finished: finished),
        ),
      ),
    );
    await show(10, false);
    await show(30, false);
    await t.pumpAndSettle();
    expect(
      t
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      .25,
    );
    await show(30, true);
    expect(find.byIcon(Icons.emoji_events_rounded), findsOneWidget);
    await show(10, true);
    expect(find.byIcon(Icons.emoji_events_rounded), findsNothing);
  });
  testWidgets('ambient motion settles, resumes, and respects reduced motion', (
    t,
  ) async {
    Future<void> show(bool reduced) => t.pumpWidget(
      MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: const RoomMotion(child: RoomGlow()),
      ),
    );
    await show(false);
    await t.pump();
    expect(t.hasRunningAnimations, isTrue);
    await t.pump(const Duration(seconds: 6));
    expect(t.hasRunningAnimations, isFalse);
    await t.pump(const Duration(seconds: 1));
    expect(t.hasRunningAnimations, isTrue);
    await show(true);
    expect(t.hasRunningAnimations, isFalse);
    await t.pumpWidget(const SizedBox());
  });
}
