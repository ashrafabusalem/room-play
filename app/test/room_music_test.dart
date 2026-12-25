import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:room_play/core/api/api_client.dart';
import 'package:room_play/data/models.dart';
import 'package:room_play/data/room_music_repository.dart';

void main() {
  test('previous and next wrap in the approved track order', () {
    const tracks = [
      RoomMusicTrack(id: 1, titleEn: 'A', titleAr: 'أ', url: ''),
      RoomMusicTrack(id: 2, titleEn: 'B', titleAr: 'ب', url: ''),
      RoomMusicTrack(id: 3, titleEn: 'C', titleAr: 'ج', url: ''),
    ];
    expect(adjacentRoomMusicTrackId(tracks, 1, next: false), 3);
    expect(adjacentRoomMusicTrackId(tracks, 3, next: true), 1);
    expect(adjacentRoomMusicTrackId(tracks, 2, next: true), 3);
    expect(adjacentRoomMusicTrackId(tracks, 9, next: true), isNull);
    expect(
      adjacentRoomMusicTrackId(tracks.take(1).toList(), 1, next: true),
      isNull,
    );
  });

  test('music position uses server clock and stops advancing when paused', () {
    const music = RoomMusic(
      source: 'library',
      playing: true,
      positionMs: 5000,
      changedAtMs: 10000,
      serverTimeMs: 12000,
      receivedAtMs: 20000,
    );
    expect(music.currentPositionMs(23000), 10000);
    const paused = RoomMusic(
      source: 'library',
      playing: false,
      positionMs: 5000,
      changedAtMs: 10000,
      serverTimeMs: 12000,
      receivedAtMs: 20000,
    );
    expect(paused.currentPositionMs(23000), 5000);
  });

  test(
    'music repository sends host controls and parses shared room state',
    () async {
      final calls = <String>[];
      final api = ApiClient(
        httpClient: MockClient((request) async {
          calls.add('${request.method} ${request.url.path} ${request.body}');
          if (request.url.path == '/api/music-tracks') {
            return http.Response(
              jsonEncode({
                'tracks': [
                  {
                    'id': 7,
                    'title_en': 'Song',
                    'title_ar': 'أغنية',
                    'url': 'https://example.com/song.mp3',
                  },
                ],
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          return http.Response(
            jsonEncode({
              'room': {
                'id': '123456',
                'name': 'Room',
                'language': 'EN',
                'music': {
                  'source': 'youtube',
                  'youtube_id': 'dQw4w9WgXcQ',
                  'playing': true,
                  'position_ms': 0,
                  'changed_at_ms': 1000,
                  'server_time_ms': 1000,
                },
              },
            }),
            200,
          );
        }),
      );
      final repository = RoomMusicRepository(api, currentUserId: '1');
      expect((await repository.tracks()).single.titleFor('ar'), 'أغنية');
      expect(
        (await repository.startYoutube(
          '123456',
          'https://youtu.be/dQw4w9WgXcQ',
        )).music?.youtubeId,
        'dQw4w9WgXcQ',
      );
      await repository.control('123456', 'pause');
      expect(calls[1], contains('PUT /api/rooms/123456/music'));
      expect(calls[1], contains('youtube_url'));
      expect(calls[2], contains('PATCH /api/rooms/123456/music'));
      api.close();
    },
  );
}
