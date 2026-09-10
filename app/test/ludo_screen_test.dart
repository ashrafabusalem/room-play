import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/features/games/ludo_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

void main() {
  for (final language in ['en', 'ar']) {
    testWidgets('Ludo dice is visible and playable in $language', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const LudoScreen(),
        ),
      );
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(LudoScreen));
      final l = AppLocalizations.of(context);
      final roll = find.widgetWithText(FilledButton, l.ludoRoll);
      expect(roll.hitTestable(), findsOneWidget);
      await tester.tap(roll);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(LudoScreen), findsOneWidget);
    });
  }
}
