import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/data/mock_data.dart';
import 'package:room_play/features/rooms/room_screen.dart';
import 'package:room_play/features/rooms/room_effect_painter.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

void main() {
  for (final language in ['en', 'ar']) {
    testWidgets('only the corner arrows resize room chat in $language', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: RoomScreen(room: MockRepository().rooms()[1]),
        ),
      );
      await tester.pumpAndSettle();
      final panel = find.byKey(const ValueKey('room-chat-panel'));
      final toggle = find.byKey(const ValueKey('room-chat-expand-toggle'));
      final initial = tester.getSize(panel).height;
      expect(initial, greaterThan(350));
      expect(toggle, findsOneWidget);
      expect(
        find.byKey(const ValueKey('room-chat-resize-handle')),
        findsNothing,
      );
      final middle = Offset(
        tester.getCenter(panel).dx,
        tester.getTopLeft(panel).dy + 84,
      );
      await tester.tapAt(middle);
      await tester.pumpAndSettle();
      expect(tester.getSize(panel).height, closeTo(initial, 1));
      await tester.dragFrom(middle, const Offset(0, -110));
      await tester.pumpAndSettle();
      expect(tester.getSize(panel).height, closeTo(initial, 1));
      final waiting = find.byKey(const ValueKey('room-waiting-u_leo'));
      expect(waiting, findsOneWidget);
      // The audience shares the row at the top of the chat, under the seats.
      expect(
        tester.getTopLeft(waiting).dy - tester.getTopLeft(panel).dy,
        inInclusiveRange(0, 30),
      );

      final initialWaitingTop = tester.getTopLeft(waiting).dy;
      final initialSeatTop = tester
          .getTopLeft(find.byKey(const ValueKey('room-seat-7')))
          .dy;
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      final tappedHeight = tester.getSize(panel).height;
      expect(tappedHeight, greaterThan(initial + 70));
      expect(tester.getTopLeft(waiting).dy, lessThan(initialWaitingTop - 50));
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('room-seat-7'))).dy,
        lessThan(initialSeatTop - 50),
      );
      expect(
        tester.getTopLeft(waiting).dy - tester.getTopLeft(panel).dy,
        inInclusiveRange(0, 30),
      );
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(tester.getSize(panel).height, lessThan(tappedHeight - 70));

      await tester.drag(toggle, const Offset(0, -110));
      await tester.pumpAndSettle();
      expect(tester.getSize(panel).height, closeTo(initial, 1));
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      final expanded = tester.getSize(panel).height;
      expect(find.byKey(const ValueKey('room-chat-composer')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('room-chat-filter')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('room-chat-filter-all')));
      await tester.pumpAndSettle();
      final history = find.descendant(
        of: panel,
        matching: find.byKey(const ValueKey('room-chat-history-all')),
      );
      await tester.drag(history, const Offset(0, 90));
      await tester.pumpAndSettle();
      expect(tester.getSize(panel).height, closeTo(expanded, 1));
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(tester.getSize(panel).height, closeTo(initial, 1));
      expect(find.byKey(const ValueKey('room-seat-1')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ten room seats form two wide rows of five in $language', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: RoomScreen(room: MockRepository().rooms().first),
        ),
      );
      await tester.pumpAndSettle();
      final points = [
        for (var i = 1; i <= 10; i++)
          tester.getCenter(find.byKey(ValueKey('room-seat-$i'))),
      ];
      for (var i = 1; i < 5; i++) {
        expect(points[i].dy, points[0].dy);
      }
      for (var i = 6; i < 10; i++) {
        expect(points[i].dy, points[5].dy);
      }
      expect(points[0].dy, lessThan(points[5].dy));
      expect(points[6].dy - points[0].dy, lessThan(200));
      expect(find.byKey(const ValueKey('room-seat-grid')), findsOneWidget);
      expect(
        find.ancestor(
          of: find.byKey(const ValueKey('room-seat-1')),
          matching: find.byType(BackdropFilter),
        ),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'expanded chat keeps all seats and waiting row visible on a short phone in $language',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 1920);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: RoomScreen(room: MockRepository().rooms()[1]),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('room-chat-expand-toggle')));
        await tester.pumpAndSettle();
        final seatGrid = find.byKey(const ValueKey('room-seat-grid'));
        final waiting = find.byKey(const ValueKey('room-waiting-strip'));
        final chat = find.byKey(const ValueKey('room-chat-panel'));
        expect(tester.getTopLeft(seatGrid).dy, greaterThanOrEqualTo(-2));
        expect(
          tester.getBottomLeft(seatGrid).dy,
          lessThanOrEqualTo(tester.getTopLeft(waiting).dy),
        );
        expect(
          tester.getTopLeft(waiting).dy - tester.getTopLeft(chat).dy,
          inInclusiveRange(0, 30),
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('waiting people stay compact under seats in $language', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: RoomScreen(room: MockRepository().rooms()[1]),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byKey(const ValueKey('room-waiting-u_leo'))).height,
        lessThanOrEqualTo(30),
      );
      final leoName = MockRepository()
          .rooms()[1]
          .members
          .firstWhere((member) => member.id == 'u_leo')
          .name;
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('room-waiting-u_leo')),
          matching: find.text(leoName),
        ),
        findsNothing,
      );
      final waiting = [
        tester.getCenter(find.byKey(const ValueKey('room-waiting-u_leo'))),
        tester.getCenter(find.byKey(const ValueKey('room-waiting-u_emily'))),
        tester.getCenter(find.byKey(const ValueKey('room-waiting-u_alex'))),
      ];
      expect(waiting[0].dy, waiting[1].dy);
      expect(waiting[1].dy, waiting[2].dy);
      final strip = tester.getRect(
        find.byKey(const ValueKey('room-waiting-strip')),
      );
      final count = tester.getRect(
        find.byKey(const ValueKey('room-audience-count')),
      );
      expect((strip.center.dy - count.center.dy).abs(), lessThanOrEqualTo(2));
      if (language == 'en') {
        expect(strip.right, lessThan(count.left));
        expect(waiting[0].dx, lessThan(waiting[1].dx));
        expect(waiting[1].dx, lessThan(waiting[2].dx));
      } else {
        expect(strip.left, greaterThan(count.right));
        expect(waiting[0].dx, greaterThan(waiting[1].dx));
        expect(waiting[1].dx, greaterThan(waiting[2].dx));
      }
      expect((waiting[1].dx - waiting[0].dx).abs(), lessThanOrEqualTo(30));
      expect((waiting[2].dx - waiting[1].dx).abs(), lessThanOrEqualTo(30));
      final seatPanel = find.byKey(const ValueKey('room-seat-grid'));
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('room-waiting-u_leo'))).dy -
            tester.getBottomLeft(seatPanel).dy,
        inInclusiveRange(8, 14),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('chat uses spare space without waiting people in $language', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: RoomScreen(
            room: MockRepository().rooms()[1].copyWith(members: const []),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final seatPanel = find.byKey(const ValueKey('room-seat-grid'));
      final chat = find.byKey(const ValueKey('room-chat-panel'));
      expect(
        tester.getTopLeft(chat).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(seatPanel).dy),
      );
      expect(tester.getSize(chat).height, greaterThan(350));
      final initialHeight = tester.getSize(chat).height;
      await tester.tap(find.byKey(const ValueKey('room-chat-expand-toggle')));
      await tester.pumpAndSettle();
      expect(tester.getSize(chat).height, greaterThan(initialHeight + 30));
      expect(tester.takeException(), isNull);
    });

    testWidgets('room effects send a full-screen celebration in $language', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: RoomScreen(room: MockRepository().rooms()[1]),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('room-tools-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('room-effects-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.auto_awesome));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      await tester.tap(find.text(language == 'ar' ? 'قلوب' : 'Hearts'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('💖'), findsWidgets);
      expect(find.byType(AnimatedBuilder), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('fireworks uses a full-screen painted effect in $language', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: RoomScreen(room: MockRepository().rooms()[1]),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('room-tools-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('room-effects-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.auto_awesome));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(language == 'ar' ? 'ألعاب نارية' : 'Fireworks'),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is CustomPaint && widget.painter is RoomEffectPainter,
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
