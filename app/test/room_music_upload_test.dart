import 'dart:convert';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/data/models.dart';
import 'package:room_play/data/room_music_repository.dart';
import 'package:room_play/data/room_repository.dart';
import 'package:room_play/features/rooms/room_music_sheet.dart';
import 'package:room_play/features/rooms/room_music_upload_sheet.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

class LargeAudioFile extends XFile {
  LargeAudioFile() : super('unused');
  @override
  String get name => 'large.mp3';
  @override
  Future<int> length() async => 25 * 1024 * 1024;
}

Map<String, dynamic> uploadedTrack() => {
  'id': 14,
  'title_en': 'My uploaded song',
  'title_ar': 'أغنيتي',
  'url': 'https://example.invalid/audio.mp3',
};
Map<String, dynamic> uploadJson(String status) => {
  'id': 'upload-1',
  'title': 'My uploaded song',
  'status': status,
  'track': status == 'ready' ? uploadedTrack() : null,
};
Future<void> musicTestApp(
  WidgetTester t,
  String language,
  bool light,
  Widget child,
) async {
  t.view.physicalSize = const Size(320, 720);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: light ? AppTheme.light : AppTheme.dark,
      locale: Locale(language),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  for (final language in ['en', 'ar']) {
    for (final light in [false, true]) {
      testWidgets(
        'upload keeps draft after failure and keyboard leaves Save visible $language $light',
        (t) async {
          var count = 0;
          final requests = <http.Request>[];
          final api = ApiClient(
            httpClient: MockClient((r) async {
              requests.add(r);
              count++;
              return http.Response(
                count == 1 ? '{}' : jsonEncode({'upload': uploadJson('ready')}),
                count == 1 ? 500 : 201,
                headers: {'content-type': 'application/json; charset=utf-8'},
              );
            }),
          );
          addTearDown(api.close);
          final events = <bool>[];
          RoomMusicUpload? result;
          await musicTestApp(
            t,
            language,
            light,
            Builder(
              builder: (ctx) => FilledButton(
                onPressed: () async {
                  result = await showModalBottomSheet<RoomMusicUpload>(
                    context: ctx,
                    isScrollControlled: true,
                    builder: (_) => RoomMusicUploadSheet(
                      roomId: '123456',
                      repository: RoomMusicRepository(api, currentUserId: '1'),
                      onPickingChanged: events.add,
                      picker: () async => XFile.fromData(
                        Uint8List.fromList([1, 2, 3]),
                        path: 'recording.wav',
                      ),
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          );
          await t.tap(find.text('open'));
          await t.pumpAndSettle();
          await t.tap(find.byKey(const Key('room-music-pick-file')));
          await t.pumpAndSettle();
          expect(events, [true, false]);
          expect(find.text('recording.wav'), findsOneWidget);
          await t.enterText(
            find.byKey(const Key('room-music-upload-title')),
            'My uploaded song',
          );
          t.view.viewInsets = const FakeViewPadding(bottom: 280);
          await t.pumpAndSettle();
          expect(
            t.getBottomLeft(find.byKey(const Key('room-music-upload-save'))).dy,
            lessThanOrEqualTo(440),
          );
          await t.tap(find.byKey(const Key('room-music-upload-save')));
          await t.pumpAndSettle();
          expect(
            find.byKey(const Key('room-music-upload-error')),
            findsOneWidget,
          );
          expect(find.text('recording.wav'), findsOneWidget);
          expect(
            t
                .widget<TextFormField>(
                  find.byKey(const Key('room-music-upload-title')),
                )
                .controller!
                .text,
            'My uploaded song',
          );
          await t.tap(find.byKey(const Key('room-music-upload-save')));
          await t.pumpAndSettle();
          expect(result?.track?.id, 14);
          expect(count, 2);
          expect(
            requests.every(
              (r) => r.url.path == '/api/rooms/123456/music-uploads',
            ),
            isTrue,
          );
          expect(requests.last.body, contains('filename="recording.wav"'));
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox());
        },
      );
    }
  }
  for (final language in ['en', 'ar']) {
    testWidgets(
      'video converts in playlist without interrupting playing music $language',
      (t) async {
        var state = '';
        var played = 0, changes = 0;
        final pickerState = <bool>[];
        final api = ApiClient(
          httpClient: MockClient((r) async {
            Object json = {};
            var status = 200;
            if (r.url.path == '/api/music-tracks') json = {'tracks': []};
            if (r.url.path.endsWith('/music-uploads')) {
              if (r.method == 'POST') {
                state = 'queued';
                status = 202;
                json = {'upload': uploadJson(state)};
              } else {
                json = {
                  'uploads': [if (state.isNotEmpty) uploadJson(state)],
                };
              }
            }
            if (r.method == 'PUT') {
              played++;
              json = {
                'room': {
                  'id': '123456',
                  'name': 'Room',
                  'language': 'EN',
                  'music': {
                    'source': 'library',
                    'playing': true,
                    'track': uploadedTrack(),
                  },
                },
              };
            }
            return http.Response(
              jsonEncode(json),
              status,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }),
        );
        addTearDown(api.close);
        const room = Room(
          id: '123456',
          name: 'Room',
          numericId: '123456',
          language: 'EN',
          memberCount: 0,
          members: [],
        );
        await musicTestApp(
          t,
          language,
          false,
          RoomMusicSheet(
            room: room,
            repository: RoomMusicRepository(api, currentUserId: '1'),
            roomRepository: RoomRepository(api, currentUserId: '1'),
            isHost: true,
            onChanged: (_) => changes++,
            onPickingAudioChanged: pickerState.add,
            picker: () async =>
                XFile.fromData(Uint8List.fromList([1, 2, 3]), path: 'clip.mp4'),
          ),
        );
        await t.ensureVisible(
          find.byKey(const Key('room-music-upload-button')),
        );
        await t.tap(find.byKey(const Key('room-music-upload-button')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const Key('room-music-pick-file')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const Key('room-music-upload-save')));
        // A queued conversion deliberately keeps a progress indicator animating.
        await t.pump();
        await t.pump(const Duration(seconds: 1));
        expect(pickerState, [true, false]);
        expect(played, 0);
        expect(changes, 0);
        expect(find.byType(RoomMusicSheet), findsOneWidget);
        expect(state, 'queued');
        state = 'ready';
        await t.pump(const Duration(seconds: 4));
        await t.pumpAndSettle();
        final track = find.byKey(const Key('room-music-track-14'));
        expect(track, findsOneWidget);
        await t.ensureVisible(track);
        await t.pumpAndSettle();
        await t.tap(
          find.descendant(of: track, matching: find.byType(IconButton)),
        );
        await t.pump();
        await t.pump(const Duration(seconds: 1));
        expect(played, 1);
        expect(changes, 1);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );
    testWidgets(
      'oversized file and picker cancellation send nothing $language',
      (t) async {
        var calls = 0, picks = 0;
        final events = <bool>[];
        final api = ApiClient(
          httpClient: MockClient((r) async {
            calls++;
            return http.Response('{}', 200);
          }),
        );
        addTearDown(api.close);
        await musicTestApp(
          t,
          language,
          false,
          RoomMusicUploadSheet(
            roomId: '123456',
            repository: RoomMusicRepository(api, currentUserId: '1'),
            onPickingChanged: events.add,
            picker: () async => picks++ == 0 ? null : LargeAudioFile(),
          ),
        );
        await t.tap(find.byKey(const Key('room-music-pick-file')));
        await t.pumpAndSettle();
        expect(find.byKey(const Key('room-music-upload-error')), findsNothing);
        await t.tap(find.byKey(const Key('room-music-pick-file')));
        await t.pumpAndSettle();
        expect(
          find.byKey(const Key('room-music-upload-error')),
          findsOneWidget,
        );
        expect(calls, 0);
        expect(events, [true, false, true, false]);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );
  }
}
