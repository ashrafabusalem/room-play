import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:room_play/features/rooms/room_video_gift.dart';

import 'room_polish_test.dart' show PolishRoomServer, openPolishedRoom;

class DragonRoomServer extends PolishRoomServer {
  String animation = 'dragon';
  bool deliver = false;
  @override
  Future<http.Response> respond(http.Request request) async {
    if (request.url.path.endsWith('/messages')) {
      requests.add(request);
      return http.Response(
        jsonEncode({
          'messages': [
            if (deliver)
              {
                'id': 'dragon-gift-1',
                'type': 'gift',
                'sender': people.last,
                'text': 'Dragon',
                'gift': {
                  'emoji': '🐉',
                  'animation': animation,
                  'name_en': 'Dragon',
                  'name_ar': 'التنين',
                  'recipient_id': '222222',
                  'recipient_name': 'Me',
                  'price': 500,
                },
              },
          ],
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    if (request.url.path == '/api/gifts') {
      return http.Response(
        jsonEncode({
          'gifts': [
            {
              'id': 55,
              'name': 'Dragon',
              'emoji': '🐉',
              'price': 500,
              'animation': animation,
            },
          ],
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    return super.respond(request);
  }
}

Future<void> flushDragonFrame(WidgetTester tester) async {
  // Native image decoding completes outside the test's simulated frame clock.
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
}

void main() {
  testWidgets('the fire ends up covering every corner of the screen', (
    t,
  ) async {
    final patience = VideoGiftEffectState.patience;
    addTearDown(() => VideoGiftEffectState.patience = patience);
    VideoGiftEffectState.patience = const Duration(minutes: 5);
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    const key = ValueKey('shot');
    Future<List<int>> cornerReds(double progress) async {
      await t.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: RepaintBoundary(
            key: key,
            child: VideoGiftEffect(gift: VideoGift.dragon, progress: progress),
          ),
        ),
      );
      final state = t.state<VideoGiftEffectState>(find.byType(VideoGiftEffect));
      for (var i = 0; i < 1500; i++) {
        if (state.shownFrame >= (progress * 97).floor()) break;
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)),
        );
        await t.pump();
      }
      expect(state.shownFrame, (progress * 97).floor());
      final box = t.renderObject<RenderRepaintBoundary>(find.byKey(key));
      return (await t.runAsync(() async {
        final image = await box.toImage();
        final data = (await image.toByteData())!;
        final reds = [
          for (final (x, y) in [(2, 2), (387, 2), (2, 841), (387, 841)])
            data.getUint8((y * image.width + x) * 4),
        ];
        image.dispose();
        return reds;
      }))!;
    }

    expect(await cornerReds(.3), everyElement(lessThan(120)));
    expect(await cornerReds(.92), everyElement(greaterThan(180)));
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
  for (final language in ['en', 'ar']) {
    testWidgets(
      'incoming dragon plays without blocking room controls $language',
      (t) async {
        String? copiedId;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
              if (call.method == 'Clipboard.setData') {
                copiedId = (call.arguments as Map)['text'] as String?;
              }
              return null;
            });
        addTearDown(
          () => TestDefaultBinaryMessengerBinding
              .instance
              .defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null),
        );
        final server = DragonRoomServer();
        await openPolishedRoom(t, language, fixture: server);
        server.deliver = true;
        await t.pump(const Duration(seconds: 2));
        await t.pump(const Duration(milliseconds: 300));
        await t.pump(const Duration(milliseconds: 1500));
        final effect = find.byKey(const ValueKey('room-dragon-animation'));
        expect(effect, findsOneWidget);
        await flushDragonFrame(t);
        expect(t.widget<VideoGiftEffect>(effect).gift, VideoGift.dragon);
        await t.tap(find.byKey(const ValueKey('room-id-copy')));
        await t.pump();
        await t.pump(const Duration(milliseconds: 100));
        expect(copiedId, '123456');
        await t.pump(const Duration(seconds: 9));
        await t.pump();
        expect(effect, findsNothing);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );
    testWidgets(
      'dragon catalogue preview is artwork rather than the emoji $language',
      (t) async {
        final server = DragonRoomServer()..balance = 1000;
        await openPolishedRoom(t, language, fixture: server);
        await t.tap(find.byKey(const ValueKey('room-open-gifts')));
        await t.pumpAndSettle();
        final card = find.byKey(const ValueKey('room-gift-55'));
        expect(
          find.descendant(of: card, matching: find.text('🐉')),
          findsNothing,
        );
        expect(
          find.descendant(of: card, matching: find.byType(VideoGiftIcon)),
          findsOneWidget,
        );
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );
  }
}
