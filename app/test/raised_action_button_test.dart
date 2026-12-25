import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/core/theme/app_colors.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/widgets/raised_action_button.dart';

void main() {
  testWidgets(
    'raised button has white text, pressed depth and disabled protection',
    (t) async {
      var taps = 0;
      Future<void> render(bool enabled) => t.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: Center(
              child: RaisedActionButton(
                onPressed: enabled ? () => taps++ : null,
                child: const Text('Publish'),
              ),
            ),
          ),
        ),
      );
      await render(true);
      final button = t.widget<FilledButton>(find.byType(FilledButton));
      expect(button.style!.foregroundColor!.resolve({}), AppColors.textPrimary);
      final gesture = await t.startGesture(t.getCenter(find.text('Publish')));
      await t.pump(const Duration(milliseconds: 150));
      await t.pump();
      final surface = t.widget<AnimatedContainer>(
        find.byWidgetPredicate(
          (widget) => widget is AnimatedContainer && widget.transform != null,
        ),
      );
      expect(surface.transform!.getTranslation().y, 3);
      await gesture.up();
      await t.pumpAndSettle();
      expect(taps, 1);
      await render(false);
      await t.pumpAndSettle();
      await t.tap(find.text('Publish'));
      await t.pumpAndSettle();
      expect(taps, 1);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'secondary actions stay white and Arabic labels wrap at large scale',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.8)),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Center(
                  child: SizedBox(
                    width: 170,
                    child: RaisedActionButton(
                      quiet: true,
                      icon: Icons.chat_bubble_outline,
                      onPressed: () {},
                      child: const Text('التعليقات الجديدة'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final button = t.widget<FilledButton>(find.byType(FilledButton));
      expect(button.style!.foregroundColor!.resolve({}), AppColors.textPrimary);
      expect(t.takeException(), isNull);
    },
  );
}
