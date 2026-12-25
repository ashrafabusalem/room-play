import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/features/rooms/room_effect_painter.dart';

void main() {
  for (final effect in [
    'fireworks',
    'aurora',
    'bubbles',
    'comets',
    'spotlight',
    'petals',
  ]) {
    testWidgets('$effect paints across a room without errors', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox.expand(
              child: CustomPaint(painter: RoomEffectPainter(effect, .5)),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
