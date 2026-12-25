import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/features/rooms/room_background_picker.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final asset in roomBackgroundPresets) {
    test('bundled room background $asset loads', () async {
      final data = await rootBundle.load(asset);
      expect(data.lengthInBytes, greaterThan(100000));
    });
  }

  for (final language in ['en', 'ar']) {
    testWidgets('room background picker selects a preset in $language', (
      tester,
    ) async {
      RoomBackgroundChoice? picked;
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async =>
                    picked = await showRoomBackgroundPicker(context),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('room-background-preset-0')), findsOneWidget);
      await tester.tap(find.byKey(const Key('room-background-preset-0')));
      await tester.pumpAndSettle();
      expect(picked?.assetPath, roomBackgroundPresets.first);
      expect(picked?.filename, 'midnight_lounge.png');
      expect(tester.takeException(), isNull);
    });
  }
}
