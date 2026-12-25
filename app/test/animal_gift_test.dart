import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/features/rooms/room_animal_effect.dart';

import 'dragon_gift_test.dart' show DragonRoomServer, flushDragonFrame;
import 'room_polish_test.dart' show openPolishedRoom;

void main() {
  for (final animal in AnimalGift.values) {
    for (final language in ['ar', 'en']) {
      testWidgets(
        '${animal.name} is available in picker and plays once in room $language',
        (t) async {
          final server = DragonRoomServer()..animation = animal.name;
          await openPolishedRoom(t, language, fixture: server);
          server.deliver = true;
          await t.pump(const Duration(seconds: 2));
          await t.pump(const Duration(milliseconds: 300));
          await flushDragonFrame(t);
          final effect = find.byKey(ValueKey('room-${animal.name}-animation'));
          expect(effect, findsOneWidget);
          expect(t.widget<AnimalEffect>(effect).animal, animal);
          await t.pump(const Duration(seconds: 5));
          expect(effect, findsNothing);
          await t.tap(find.byKey(const ValueKey('room-open-gifts')));
          await t.pumpAndSettle();
          final icon = find.descendant(
            of: find.byKey(const ValueKey('room-gift-55')),
            matching: find.byType(AnimalEffect),
          );
          expect(t.widget<AnimalEffect>(icon).thumbnail, isTrue);
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox());
        },
      );
    }
  }
}
