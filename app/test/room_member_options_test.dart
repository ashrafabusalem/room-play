import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/features/profile/public_profile_screen.dart';

import 'room_polish_test.dart' show PolishRoomServer, openPolishedRoom;

class _SeatServer extends PolishRoomServer {
  bool shakerMuted = false;
  @override
  Map<String, Object?> get room {
    final value = super.room;
    (value['seats']! as List)[1] = {
      'position': 2,
      'user': people.last,
      'mic_muted': shakerMuted,
    };
    return value;
  }
}

Finder _option(String name) => find.byKey(ValueKey('room-member-$name'));

void main() {
  for (final language in ['en', 'ar']) {
    testWidgets('a member sees only profile and gift for others $language', (
      t,
    ) async {
      await openPolishedRoom(t, language, fixture: _SeatServer());
      await t.tap(find.text('Shaker').first);
      await t.pumpAndSettle();
      expect(find.byType(PublicProfileScreen), findsNothing);
      expect(_option('profile'), findsOneWidget);
      expect(_option('gift'), findsOneWidget);
      for (final name in ['mute', 'unseat', 'remove', 'leave-seat']) {
        expect(_option(name), findsNothing);
      }
      await t.tap(_option('profile'));
      await t.pumpAndSettle();
      final panel = find.byKey(const ValueKey('room-profile-panel'));
      expect(t.getSize(panel).height, closeTo(844 * .40, 1));
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('a manager closes a mic and frees a seat $language', (t) async {
      final server = await openPolishedRoom(
        t,
        language,
        manager: true,
        fixture: _SeatServer(),
      );
      Future<void> choose(String name) async {
        await t.tap(find.text('Shaker').first);
        await t.pumpAndSettle();
        await t.tap(_option(name));
        await t.pumpAndSettle();
      }

      await choose('mute');
      await choose('unseat');
      expect(
        server.requests.where((r) => r.url.path.endsWith('/seats/2/mute')),
        hasLength(1),
      );
      expect(
        server.requests.where(
          (r) =>
              r.method == 'DELETE' &&
              r.url.path.endsWith('/members/333333/seat'),
        ),
        hasLength(1),
      );
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('my own seat offers my mic and leaving $language', (t) async {
      final server = await openPolishedRoom(t, language);
      await t.tap(find.byKey(const ValueKey('room-seat-1')));
      await t.pumpAndSettle();
      expect(_option('gift'), findsNothing);
      expect(_option('leave-seat'), findsOneWidget);
      await t.tap(_option('my-mic'));
      await t.pumpAndSettle();
      expect(server.micMuted, isFalse);
      expect(server.seated, isTrue);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('every manager option fits a short phone', (t) async {
    await openPolishedRoom(t, 'ar', manager: true, fixture: _SeatServer());
    t.view.physicalSize = const Size(360, 640);
    await t.pumpAndSettle();
    await t.tap(find.text('Shaker').first);
    await t.pumpAndSettle();
    expect(_option('remove').hitTestable(), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}
