import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/features/games/pool_screen.dart';
import 'package:room_play/features/games/pool_painter.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

void main() {
  for (final locale in ['en', 'ar']) {
    testWidgets(
      'pool pull-release makes a shot and remains stable in $locale',
      (t) async {
        t.view.physicalSize = const Size(844, 390);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            locale: Locale(locale),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const PoolScreen(platformEffects: false),
          ),
        );
        final screenContext = t.element(find.byType(PoolScreen));
        final l = AppLocalizations.of(screenContext);
        final power = find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == l.poolPullRelease,
        );
        final p = t.getTopLeft(power) + const Offset(12, 20);
        final drag = await t.startGesture(p);
        await drag.moveBy(const Offset(0, 130));
        await t.pump();
        await drag.up();
        for (var i = 0; i < 25; i++) {
          await t.pump(const Duration(milliseconds: 16));
        }
        PoolActionPainter painter() => t
            .widgetList<CustomPaint>(find.byType(CustomPaint))
            .map((w) => w.painter)
            .whereType<PoolActionPainter>()
            .first;
        expect(painter().table.moving, true);
        for (var i = 0; i < 1100; i++) {
          await t.pump(const Duration(milliseconds: 16));
        }
        expect(painter().table.moving, false);
        expect(painter().table.rules.breakShot, false);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );
  }
}
