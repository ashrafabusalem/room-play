import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:room_play/features/rooms/room_dragon_effect.dart';
import 'package:room_play/features/rooms/room_dragon_painter.dart';
import 'package:room_play/features/rooms/room_screen.dart';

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

Future<ui.Image> loadDragonPortrait() async {
  final bytes = await rootBundle.load(RoomDragonEffect.portraitPath);
  final codec = await ui.instantiateImageCodec(bytes.buffer.asUint8List());
  final frame = await codec.getNextFrame();
  codec.dispose();
  return frame.image;
}

Future<ui.Image> loadDragonFire() async {
  final bytes = await rootBundle.load(RoomDragonEffect.firePath);
  final codec = await ui.instantiateImageCodec(bytes.buffer.asUint8List());
  final frame = await codec.getNextFrame();
  codec.dispose();
  return frame.image;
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
  test('head moves independently on entry and fire follows the mouth', () {
    const size = Size(390, 844);
    Offset local(double t) {
      final hero = RoomDragonPainter.heroBounds(size, t);
      return (RoomDragonPainter.mouthFor(hero, t) - hero.center) / hero.width;
    }

    expect((local(.04) - local(0)).distance, greaterThan(.005));
    expect(local(.41).dy, lessThan(local(.51).dy));
    for (final t in [.501, .515, .56, .62]) {
      final mouth = RoomDragonPainter.mouthFor(
        RoomDragonPainter.heroBounds(size, t),
        t,
      );
      final fire = RoomDragonPainter.fireBounds(size, t);
      expect(fire.center.dx, closeTo(mouth.dx, .001));
      expect(fire.top + fire.height * .38, closeTo(mouth.dy, .001));
    }
  });
  test('opening starts with a wing beat and keeps the same face centered', () {
    const size = Size(390, 844);
    final start = RoomDragonPainter.heroBounds(size, 0);
    expect(
      RoomDragonPainter.wingBeat(.015, 1),
      isNot(RoomDragonPainter.wingBeat(0, 1)),
    );
    for (final t in [.04, .15, .28, .40, .52]) {
      final bounds = RoomDragonPainter.heroBounds(size, t);
      expect(bounds.center.dx, closeTo(start.center.dx, 1e-6));
      expect(bounds.width, greaterThan(start.width));
    }
    expect(
      RoomDragonPainter.heroBounds(size, .52).height,
      greaterThan(size.height),
    );
    expect(RoomDragonEffect.duration, const Duration(seconds: 8));
  });
  test(
    'close-up fills a portrait phone and the fire covers every screen edge',
    () {
      for (final size in [
        const Size(360, 740),
        const Size(390, 844),
        const Size(600, 1024),
      ]) {
        final hero = RoomDragonPainter.heroBounds(size, .46);
        expect(hero.height, greaterThan(size.height * .85));
        expect(hero.width, greaterThan(size.width));
        expect(hero.center.dx, size.width * .5);
        final fire = RoomDragonPainter.fireBounds(size, .72);
        expect(fire.contains(Offset.zero), isTrue);
        expect(fire.contains(Offset(size.width, size.height)), isTrue);
      }
      expect(RoomDragonPainter.fireOpacity(.4), 0);
      expect(RoomDragonPainter.fireOpacity(.7), greaterThan(.9));
      expect(RoomDragonPainter.fireOpacity(1), 0);
    },
  );
  testWidgets('camera fire is bundled with real alpha and portrait detail', (
    t,
  ) async {
    final image = await t.runAsync(loadDragonFire);
    addTearDown(image!.dispose);
    expect(image.width, 1024);
    expect(image.height, 1536);
    final data = await t.runAsync(
      () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
    );
    expect(data!.getUint8(3), lessThan(4));
    expect(
      data.getUint8(
        ((image.height ~/ 2) * image.width + image.width ~/ 2) * 4 + 3,
      ),
      greaterThan(150),
    );
  });
  testWidgets('original dragon atlas has transparent margins', (t) async {
    final image = await t.runAsync(loadDragonPortrait);
    addTearDown(image!.dispose);
    expect(image.width, 1536);
    expect(image.height, 1024);
    final data = await t.runAsync(
      () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
    );
    var transparent = 0;
    for (var i = 3; i < data!.lengthInBytes; i += 4) {
      if (data.getUint8(i) == 0) transparent++;
    }
    expect(transparent, greaterThan(image.width * image.height * .25));
  });
  testWidgets('dragon frame paints flight fire and thumbnail without errors', (
    t,
  ) async {
    final image = await t.runAsync(loadDragonPortrait);
    addTearDown(image!.dispose);
    final fire = await t.runAsync(loadDragonFire);
    addTearDown(fire!.dispose);
    for (final progress in [0.0, .15, .35, .6, .85, 1.0]) {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomPaint(
              painter: RoomDragonPainter(progress, dragon: image, fire: fire),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      );
      expect(t.takeException(), isNull);
    }
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 44,
            height: 44,
            child: CustomPaint(
              painter: RoomDragonPainter(.45, dragon: image, thumbnail: true),
            ),
          ),
        ),
      ),
    );
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('dragon widget survives repeated gifts and reduced motion', (
    t,
  ) async {
    for (var i = 0; i < 3; i++) {
      await t.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: i == 2),
            child: const SizedBox.expand(child: RoomDragonEffect(progress: .5)),
          ),
        ),
      );
      await t.runAsync(
        () => RoomDragonEffect.warmUp(t.element(find.byType(RoomDragonEffect))),
      );
      await flushDragonFrame(t);
      final painter =
          t
                  .widget<CustomPaint>(
                    find.descendant(
                      of: find.byType(RoomDragonEffect),
                      matching: find.byType(CustomPaint),
                    ),
                  )
                  .painter!
              as RoomDragonPainter;
      expect(painter.dragon, isNotNull);
      expect(painter.fire, isNotNull);
      expect(painter.reducedMotion, i == 2);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    }
  });
  for (final language in ['en', 'ar']) {
    testWidgets(
      'incoming dragon uses 3D artwork without blocking room controls $language',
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
        await t.runAsync(
          () => RoomDragonEffect.warmUp(t.element(find.byType(RoomScreen))),
        );
        server.deliver = true;
        await t.pump(const Duration(seconds: 2));
        await t.pump(const Duration(milliseconds: 300));
        await t.pump(const Duration(milliseconds: 4800));
        final effect = find.byKey(const ValueKey('room-dragon-animation'));
        expect(effect, findsOneWidget);
        await flushDragonFrame(t);
        final painter =
            t
                    .widget<CustomPaint>(
                      find.descendant(
                        of: effect,
                        matching: find.byType(CustomPaint),
                      ),
                    )
                    .painter!
                as RoomDragonPainter;
        expect(painter.dragon, isNotNull);
        expect(painter.fire, isNotNull);
        expect(painter.progress, greaterThan(.6));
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
          find.descendant(of: card, matching: find.byType(RoomDragonEffect)),
          findsOneWidget,
        );
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );
  }
}
