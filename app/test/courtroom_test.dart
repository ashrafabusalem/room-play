import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/features/rooms/room_courtroom_stage.dart';
import 'package:room_play/features/rooms/room_seat_count_selector.dart';
import 'package:room_play/features/rooms/room_seat_layout.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

import 'room_experience_test.dart' show pumpExperience;

void main() {
  test('courtroom previews match the judge, lawyers, parties and witness', () {
    expect(roomSeatRowSizes(6, type: 'courtroom'), [1, 2, 2, 1]);
    expect(roomSeatRowSizes(8, type: 'courtroom'), [1, 2, 2, 1, 2]);
    expect(roomSeatRowSizes(10, type: 'courtroom'), [1, 2, 2, 1, 4]);
  });
  for (final language in ['en', 'ar']) {
    for (final light in [false, true]) {
      testWidgets(
        'courtroom shows six roles and usable chat at 320px $language light=$light',
        (t) async {
          await pumpExperience(
            t,
            language,
            'courtroom',
            light: light,
            width: 320,
          );
          for (final role in courtroomRoles) {
            expect(
              find.byKey(ValueKey('courtroom-seat-$role')),
              findsOneWidget,
            );
          }
          double top(String role) =>
              t.getTopLeft(find.byKey(ValueKey('courtroom-seat-$role'))).dy;
          expect(top('lawyer_two'), lessThan(top('defendant')));
          expect(top('defendant'), top('claimant'));
          expect(top('claimant'), lessThan(top('witness')));
          expect(
            t.getTopLeft(find.byKey(const ValueKey('courtroom-seat-judge'))).dy,
            lessThan(
              t
                  .getTopLeft(
                    find.byKey(const ValueKey('courtroom-seat-lawyer_one')),
                  )
                  .dy,
            ),
          );
          expect(find.byKey(const ValueKey('courtroom-manage')), findsNothing);
          expect(
            find.byKey(const ValueKey('room-waiting-strip')),
            findsOneWidget,
          );
          final l = AppLocalizations.of(
            t.element(find.byType(RoomCourtroomStage)),
          );
          await t.tap(find.byKey(const ValueKey('courtroom-seat-judge')));
          await t.pump();
          expect(find.text(l.roomCourtReserved), findsOneWidget);
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox());
        },
      );
    }
    testWidgets(
      'owner assigns courtroom roles without seating participants $language',
      (t) async {
        final server = await pumpExperience(
          t,
          language,
          'courtroom',
          owner: true,
          width: 320,
        );
        await t.tap(find.byKey(const ValueKey('courtroom-manage')));
        await t.pumpAndSettle();
        final l = AppLocalizations.of(
          t.element(find.byType(RoomCourtroomStage)),
        );
        final judge = find.byKey(const ValueKey('courtroom-role-judge-111111'));
        await t.tap(judge);
        await t.pumpAndSettle();
        await t.tap(find.text(l.roomCourtUnassigned).last);
        await t.pumpAndSettle();
        await t.tap(find.byKey(const ValueKey('courtroom-save-roles')));
        await t.pumpAndSettle();
        final request = server.requests.lastWhere(
          (r) => r.url.path.endsWith('/courtroom'),
        );
        expect((jsonDecode(request.body)['roles'] as Map)['judge'], isNull);
        expect(
          server.room['seats'].every((seat) => seat['user'] == null),
          isTrue,
        );
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );
    testWidgets(
      'courtroom seat selector offers only six, eight and ten $language',
      (t) async {
        await pumpExperience(t, language, 'courtroom', owner: true, width: 320);
        final context = t.element(find.byType(RoomCourtroomStage));
        final l = AppLocalizations.of(context);
        // Use the same localizations and theme as the actual room.
        await t.pumpWidget(
          MaterialApp(
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: RoomSeatCountSelector(
                value: 6,
                roomType: 'courtroom',
                onChanged: (_) {},
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(find.byKey(const ValueKey('room-seat-count-4')), findsNothing);
        for (final count in [6, 8, 10]) {
          expect(
            find.byKey(ValueKey('room-seat-count-$count')),
            findsOneWidget,
          );
        }
        expect(find.text(l.roomSeatCount), findsOneWidget);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );
  }
}
