import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/data/mock_data.dart';
import 'package:room_play/features/games/color_clash_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

import 'card_fixtures.dart';

void main() {
  for (final language in ['en', 'ar']) {
    testWidgets('Card table plays and updates without leaving in $language', (
      t,
    ) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final actions = <Map<String, dynamic>>[];
      final c = cardFixture(onAction: actions.add);
      addTearDown(c.dispose);
      await t.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ColorClashScreen(
            room: const MockRepository().rooms().first,
            connection: c,
          ),
        ),
      );
      await t.pumpAndSettle();
      final card = find.byWidgetPredicate(
        (w) => w is ClashCard && w.value == '7',
      );
      await t.ensureVisible(card);
      await t.tap(card);
      await t.pumpAndSettle();
      expect(actions.single['card'], 1);
      expect(actions.single['version'], 3);
      expect(c.state['turn'], 1);
      expect((c.state['hand'] as List).length, 3);
      expect(t.takeException(), isNull);
    });
  }
}
