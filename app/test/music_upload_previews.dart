import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/data/room_music_repository.dart';
import 'package:room_play/features/rooms/room_music_upload_sheet.dart';

import 'room_music_upload_test.dart' show musicTestApp;

void main() {
  setUpAll(() async {
    for (final font in [
      ('Inter', 'assets/fonts/Inter-Variable.ttf'),
      ('Cairo', 'assets/fonts/Cairo-Variable.ttf'),
      (
        'MaterialIcons',
        r'C:\src\flutter\bin\cache\artifacts\material_fonts\materialicons-regular.otf',
      ),
    ]) {
      final bytes = await File(font.$2).readAsBytes();
      await (FontLoader(
        font.$1,
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });
  for (final language in ['en', 'ar']) {
    for (final light in [false, true]) {
      testWidgets('music upload preview $language $light', (t) async {
        final api = ApiClient();
        addTearDown(api.close);
        await musicTestApp(
          t,
          language,
          light,
          Align(
            alignment: Alignment.bottomCenter,
            child: Material(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              child: RoomMusicUploadSheet(
                roomId: '123456',
                repository: RoomMusicRepository(api, currentUserId: '1'),
                picker: () async => XFile.fromData(
                  Uint8List.fromList([1, 2]),
                  path: 'My original recording.mp4',
                ),
              ),
            ),
          ),
        );
        await t.tap(find.byKey(const Key('room-music-pick-file')));
        await t.pumpAndSettle();
        final suffix = '${light ? 'light' : 'dark'}-$language';
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../../outputs/v113-upload-$suffix.png'),
        );
        t.view.viewInsets = const FakeViewPadding(bottom: 280);
        await t.tap(find.byKey(const Key('room-music-upload-title')));
        await t.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../../outputs/v113-keyboard-$suffix.png'),
        );
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      });
    }
  }
}
