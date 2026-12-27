import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/features/rooms/room_video_gift.dart';

import 'dragon_gift_test.dart' show DragonRoomServer, flushDragonFrame;
import 'room_polish_test.dart' show openPolishedRoom;

void main() {
  for (final gift in VideoGift.values) {
    for (final language in ['ar', 'en']) {
      testWidgets(
        '${gift.name} is in the picker and plays once in room $language',
        (t) async {
          final server = DragonRoomServer()..animation = gift.name;
          await openPolishedRoom(t, language, fixture: server);
          server.deliver = true;
          await t.pump(const Duration(seconds: 2));
          await t.pump(const Duration(milliseconds: 300));
          await flushDragonFrame(t);
          final effect = find.byKey(ValueKey('room-${gift.name}-animation'));
          expect(effect, findsOneWidget);
          await t.pump(const Duration(seconds: 5));
          expect(effect, findsNothing);
          await t.tap(find.byKey(const ValueKey('room-open-gifts')));
          await t.pumpAndSettle();
          expect(
            find.descendant(
              of: find.byKey(const ValueKey('room-gift-55')),
              matching: find.byType(VideoGiftIcon),
            ),
            findsOneWidget,
          );
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox());
        },
      );
    }

    testWidgets('${gift.name} clip is transparent and long enough', (t) async {
      await t.runAsync(() async {
        final data = await rootBundle.load(gift.clip);
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        expect(codec.frameCount, greaterThan(60));
        final frame = (await codec.getNextFrame()).image;
        final pixels = (await frame.toByteData())!;
        expect(pixels.getUint8(3), 0, reason: 'the corner must be clear');
        frame.dispose();
        codec.dispose();
        await rootBundle.load(gift.icon);
      });
    });

    for (final still in [false, true]) {
      testWidgets(
        '${gift.name} ${still ? 'stands still without motion' : 'keeps up'}',
        (t) async {
          Future<void> at(double progress) async {
            await t.pumpWidget(
              MediaQuery(
                data: MediaQueryData(disableAnimations: still),
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: VideoGiftEffect(gift: gift, progress: progress),
                ),
              ),
            );
            for (var i = 0; i < 60; i++) {
              await t.runAsync(
                () => Future<void>.delayed(const Duration(milliseconds: 10)),
              );
              await t.pump();
            }
          }

          await at(.02);
          final state = t.state<VideoGiftEffectState>(
            find.byType(VideoGiftEffect),
          );
          final first = state.shownFrame;
          expect(first, greaterThanOrEqualTo(0));
          await at(.2);
          expect(state.shownFrame, still ? 0 : greaterThan(first));
          // Closing it half way through a frame must not fail.
          await t.pumpWidget(const SizedBox());
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 60)),
          );
          expect(t.takeException(), isNull);
        },
      );
    }
  }
}
