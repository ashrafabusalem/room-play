import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/features/auth/auth_controller.dart';
import 'package:room_play/features/profile/public_profile_screen.dart';
import 'package:room_play/features/rooms/room_dragon_painter.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

void main() {
  setUpAll(() async {
    for (final font in [
      ('Inter', 'Inter-Variable.ttf'),
      ('Cairo', 'Cairo-Variable.ttf'),
    ]) {
      final bytes = await File('assets/fonts/${font.$2}').readAsBytes();
      await (FontLoader(font.$1)..addFont(
            Future.value(ByteData.view(Uint8List.fromList(bytes).buffer)),
          ))
          .load();
    }
    final icons = await File(
      r'C:\src\flutter\bin\cache\artifacts\material_fonts\materialicons-regular.otf',
    ).readAsBytes();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(Future.value(ByteData.sublistView(icons)))).load();
  });
  testWidgets('dragon artwork preview', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: CustomPaint(
            painter: const RoomDragonPainter(.4),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../outputs/room-dragon-preview.png'),
    );
  });
  for (final lang in ['en', 'ar']) {
    testWidgets('compact room profile preview $lang', (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final auth = AuthController(
        api: ApiClient(
          httpClient: MockClient(
            (_) async => http.Response(
              jsonEncode({
                'profile': {
                  'id': '333333',
                  'name': lang == 'ar' ? 'شاكر' : 'Shaker',
                  'level': 18,
                  'bio': lang == 'ar'
                      ? 'أهلًا بالأصدقاء في غرفتنا'
                      : 'Good games and good company.',
                },
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            ),
          ),
        ),
      );
      addTearDown(auth.dispose);
      late BuildContext ctx;
      await t.pumpWidget(
        AuthScope(
          controller: auth,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.dark,
            locale: Locale(lang),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) {
                ctx = context;
                return const Scaffold();
              },
            ),
          ),
        ),
      );
      showModalBottomSheet<void>(
        context: ctx,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (_) => SizedBox(
          height: 844 * .52,
          child: PublicProfileScreen(
            userId: '333333',
            inRoom: true,
            compact: true,
            onGift: () {},
          ),
        ),
      );
      await t.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../../outputs/room-compact-profile-$lang.png'),
      );
    });
  }
}
