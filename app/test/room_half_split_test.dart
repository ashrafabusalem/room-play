import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/data/mock_data.dart';
import 'package:room_play/data/models.dart';
import 'package:room_play/features/rooms/room_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

const _panel = ValueKey('room-chat-panel');
const _toggle = ValueKey('room-chat-expand-toggle');

Future<void> _open(
  WidgetTester t,
  Size size,
  String language, {
  int seats = 10,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final room = MockRepository().rooms()[1];
  await t.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      locale: Locale(language),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: RoomScreen(
        room: room.copyWith(
          seats: [for (var i = 1; i <= seats; i++) Seat(index: i)],
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  for (final language in ['en', 'ar']) {
    for (final size in const [Size(360, 720), Size(390, 844), Size(412, 915)]) {
      for (final seats in [4, 10]) {
        testWidgets(
          '$seats seats and chat share a ${size.width}x${size.height} screen in $language',
          (t) async {
            await _open(t, size, language, seats: seats);
            final top = t.getTopLeft(find.byKey(_panel)).dy;
            expect(top, closeTo(size.height / 2, 2));
            // The header is still at the top and every seat is above the chat.
            expect(
              t.getTopLeft(find.byKey(const ValueKey('room-header'))).dy,
              closeTo(0, 2),
            );
            for (var i = 1; i <= seats; i++) {
              expect(
                t.getBottomLeft(find.byKey(ValueKey('room-seat-$i'))).dy,
                lessThanOrEqualTo(top),
              );
            }
            await t.tap(find.byKey(_toggle));
            await t.pumpAndSettle();
            expect(t.getTopLeft(find.byKey(_panel)).dy, lessThan(top - 60));
            await t.tap(find.byKey(_toggle));
            await t.pumpAndSettle();
            expect(t.getTopLeft(find.byKey(_panel)).dy, closeTo(top, 2));
            expect(t.takeException(), isNull);
          },
        );
      }
    }

    testWidgets('twenty seats stay visible over the chat in $language', (
      t,
    ) async {
      await _open(t, const Size(390, 844), language, seats: 20);
      expect(
        t.getBottomLeft(find.byKey(const ValueKey('room-seat-20'))).dy,
        lessThanOrEqualTo(t.getTopLeft(find.byKey(_panel)).dy),
      );
      expect(
        t.getTopLeft(find.byKey(const ValueKey('room-header'))).dy,
        closeTo(0, 2),
      );
      expect(t.takeException(), isNull);
    });
  }
}
