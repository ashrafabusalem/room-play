import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/data/models.dart';
import 'package:room_play/data/room_music_repository.dart';
import 'package:room_play/data/room_repository.dart';
import 'package:room_play/features/rooms/room_music_sheet.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

void main() {
  for (final language in ['en', 'ar']) {
    testWidgets(
      'Music controls are disabled until a track starts in $language',
      (tester) async {
        tester.view.physicalSize = const Size(960, 1920);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        final api = ApiClient(
          httpClient: MockClient(
            (_) async => http.Response('{"tracks":[]}', 200),
          ),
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
        Widget screen({required bool isHost}) => MaterialApp(
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: RoomMusicSheet(
              room: room,
              repository: RoomMusicRepository(api, currentUserId: '1'),
              roomRepository: RoomRepository(api, currentUserId: '1'),
              isHost: isHost,
              onChanged: (_) {},
            ),
          ),
        );
        await tester.pumpWidget(screen(isHost: true));
        await tester.pumpAndSettle();
        for (final key in [
          'room-music-sheet-previous',
          'room-music-sheet-toggle',
          'room-music-sheet-next',
        ]) {
          expect(
            tester.widget<IconButton>(find.byKey(ValueKey(key))).onPressed,
            isNull,
          );
        }
        await tester.pumpWidget(screen(isHost: false));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('room-music-sheet-toggle')),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('Music screen controls the shared playlist in $language', (
      tester,
    ) async {
      var currentId = 1;
      var playing = true;
      var hasMusic = true;
      final requests = <String>[];
      final paths = <String>[];
      Map<String, dynamic> track(int id) => {
        'id': id,
        'title_en': 'Track $id',
        'title_ar': 'مقطع $id',
        'url': '',
      };
      Map<String, dynamic> room() => {
        'id': '123456',
        'name': 'Room',
        'language': 'EN',
        'music': hasMusic
            ? {
                'source': 'library',
                'playing': playing,
                'track': track(currentId),
                'position_ms': 0,
                'changed_at_ms': 0,
                'server_time_ms': 0,
              }
            : null,
      };
      final api = ApiClient(
        httpClient: MockClient((request) async {
          paths.add(request.url.path);
          if (request.url.path == '/api/music-tracks') {
            return http.Response(
              jsonEncode({
                'tracks': [track(1), track(2), track(3)],
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          requests.add('${request.method} ${request.url.path} ${request.body}');
          if (request.method == 'PUT') {
            currentId = (jsonDecode(request.body) as Map)['track_id'] as int;
            playing = true;
            hasMusic = true;
          } else if (request.method == 'PATCH') {
            final action = (jsonDecode(request.body) as Map)['action'];
            playing = action == 'resume';
            if (action == 'stop') hasMusic = false;
          }
          return http.Response(
            jsonEncode({'room': room()}),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
      addTearDown(api.close);
      final updates = <Room>[];
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: RoomMusicSheet(
              room: Room.fromJson(room()),
              repository: RoomMusicRepository(api, currentUserId: '1'),
              roomRepository: RoomRepository(api, currentUserId: '1'),
              isHost: true,
              onChanged: updates.add,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      expect(paths, contains('/api/music-tracks'));
      expect(find.byKey(const ValueKey('room-music-track-2')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('room-music-track-equalizer-1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('room-music-sheet-now-playing')),
        findsOneWidget,
      );
      final stop = find.byKey(const ValueKey('room-music-sheet-stop'));
      expect(
        tester.getCenter(stop).dx,
        closeTo(
          tester.view.physicalSize.width / tester.view.devicePixelRatio / 2,
          1,
        ),
      );
      expect(
        tester
            .widget<IconButton>(
              find.byKey(const ValueKey('room-music-sheet-previous')),
            )
            .onPressed,
        isNotNull,
      );

      await tester.tap(find.byKey(const ValueKey('room-music-sheet-previous')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      expect(currentId, 3);
      expect(updates.last.music?.track?.id, 3);
      expect(
        find.byKey(const ValueKey('room-music-track-equalizer-3')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('room-music-sheet-next')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      expect(currentId, 1);

      await tester.tap(find.byKey(const ValueKey('room-music-sheet-toggle')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      expect(playing, isFalse);
      expect(updates.last.music?.playing, isFalse);
      expect(
        find.byKey(const ValueKey('room-music-track-equalizer-1')),
        findsNothing,
      );
      expect(requests.where((request) => request.startsWith('PUT ')).length, 2);
      expect(requests.last, contains('"action":"pause"'));

      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('room-music-track-1')),
          matching: find.byType(IconButton),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      expect(playing, isTrue);
      expect(
        find.byKey(const ValueKey('room-music-track-equalizer-1')),
        findsOneWidget,
      );

      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('room-music-track-2')),
          matching: find.byType(IconButton),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      expect(currentId, 2);
      expect(
        find.byKey(const ValueKey('room-music-track-equalizer-2')),
        findsOneWidget,
      );

      await tester.tap(stop);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      expect(hasMusic, isFalse);
      expect(
        find.byKey(const ValueKey('room-music-track-equalizer-2')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
