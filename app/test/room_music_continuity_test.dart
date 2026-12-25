import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/data/models.dart';
import 'package:room_play/features/rooms/room_music_audio.dart';
import 'package:room_play/features/rooms/room_music_player.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

class _RecordingPlayer extends AudioPlayer {
  int sources = 0;
  int seeks = 0;
  int resumes = 0;
  int pauses = 0;
  int stops = 0;
  int disposes = 0;

  @override
  Future<void> setReleaseMode(ReleaseMode mode) async {}

  @override
  Future<void> setSourceUrl(String url, {String? mimeType}) async => sources++;

  @override
  Future<void> seek(Duration position) async => seeks++;

  @override
  Future<void> resume() async => resumes++;

  @override
  Future<void> pause() async => pauses++;

  @override
  Future<void> stop() async => stops++;

  @override
  Future<void> dispose() async => disposes++;
}

void main() {
  testWidgets(
    'room-to-bubble navigation keeps one uninterrupted library player',
    (tester) async {
      final player = _RecordingPlayer();
      final audio = RoomMusicAudioController(playerFactory: () => player);
      addTearDown(audio.dispose);
      const music = RoomMusic(
        source: 'library',
        playing: true,
        positionMs: 1000,
        revision: 7,
        changedAtMs: 1000,
        serverTimeMs: 1000,
        receivedAtMs: 1000,
        track: RoomMusicTrack(
          id: 1,
          titleEn: 'Song',
          titleAr: 'أغنية',
          url: 'https://example.com/song.mp3',
        ),
      );

      Widget screen(String location, {bool audioEnabled = true}) => MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: RoomMusicAudioScope(
          controller: audio,
          child: Scaffold(
            body: RoomMusicPlayer(
              key: ValueKey(location),
              music: music,
              visible: location == 'room',
              audioEnabled: audioEnabled,
            ),
          ),
        ),
      );

      await tester.pumpWidget(screen('room'));
      await tester.pump();
      expect([player.sources, player.seeks, player.resumes], [1, 1, 1]);

      await tester.pumpWidget(screen('bubble'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        [player.sources, player.seeks, player.resumes, player.pauses],
        [1, 1, 1, 0],
      );

      await tester.pumpWidget(screen('messages'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        [player.sources, player.seeks, player.resumes, player.pauses],
        [1, 1, 1, 0],
      );

      await tester.pumpWidget(screen('room'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        [player.sources, player.seeks, player.resumes, player.pauses],
        [1, 1, 1, 0],
      );

      await tester.pumpWidget(screen('bubble', audioEnabled: false));
      await tester.pump();
      expect(player.pauses, 1); // Games still intentionally pause room music.
      await tester.pumpWidget(screen('bubble'));
      await tester.pump();
      expect([player.sources, player.resumes], [1, 2]);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 600));
      expect([player.stops, player.disposes], [1, 1]);
      expect(tester.takeException(), isNull);
    },
  );
}
