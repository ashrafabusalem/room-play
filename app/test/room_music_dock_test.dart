import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/core/theme/app_theme.dart';
import 'package:room_play/data/mock_data.dart';
import 'package:room_play/data/models.dart';
import 'package:room_play/features/rooms/room_music_audio.dart';
import 'package:room_play/features/rooms/room_music_player.dart';
import 'package:room_play/features/rooms/room_screen.dart';
import 'package:room_play/l10n/gen/app_localizations.dart';

class _RecordingAudioPlayer extends AudioPlayer {
  int seeks = 0;
  int resumes = 0;
  int pauses = 0;

  @override
  Future<void> setReleaseMode(ReleaseMode releaseMode) async {}

  @override
  Future<void> setSourceUrl(String url, {String? mimeType}) async {}

  @override
  Future<void> seek(Duration position) async => seeks++;

  @override
  Future<void> resume() async => resumes++;

  @override
  Future<void> pause() async => pauses++;

  @override
  Future<void> dispose() async {}
}

void main() {
  testWidgets('opening room panels does not restart library audio', (
    tester,
  ) async {
    final audio = _RecordingAudioPlayer();
    final music = RoomMusic(
      source: 'library',
      playing: true,
      positionMs: 0,
      changedAtMs: 0,
      serverTimeMs: 0,
      receivedAtMs: DateTime.now().millisecondsSinceEpoch,
      track: const RoomMusicTrack(
        id: 1,
        titleEn: 'Track',
        titleAr: 'مقطع',
        url: 'https://example.com/track.mp3',
      ),
    );
    Widget player({required bool visible, bool enabled = true}) => MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: RoomMusicPlayer(
          music: music,
          visible: visible,
          audioEnabled: enabled,
          audioPlayerFactory: () => audio,
        ),
      ),
    );

    await tester.pumpWidget(player(visible: true));
    await tester.pump();
    final seeks = audio.seeks;
    final resumes = audio.resumes;
    expect(seeks, 1);
    expect(resumes, 1);

    await tester.pumpWidget(player(visible: false));
    await tester.pump();
    await tester.pumpWidget(player(visible: true));
    await tester.pump();
    expect(audio.seeks, seeks);
    expect(audio.resumes, resumes);
    expect(audio.pauses, 0);

    await tester.pumpWidget(player(visible: true, enabled: false));
    await tester.pump();
    expect(audio.pauses, 1);
    expect(tester.takeException(), isNull);
  });

  for (final language in ['en', 'ar']) {
    testWidgets('equalizer animates only while music plays in $language', (
      tester,
    ) async {
      Widget player({required bool playing}) => MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Center(child: RoomMusicEqualizer(playing: playing)),
        ),
      );

      await tester.pumpWidget(player(playing: true));
      final equalizer = find.byKey(const ValueKey('room-music-equalizer'));
      final firstBar = find.byKey(const ValueKey('room-music-equalizer-bar-0'));
      expect(equalizer, findsOneWidget);
      final initialHeight = tester.getSize(firstBar).height;
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.getSize(firstBar).height, isNot(initialHeight));

      await tester.pumpWidget(player(playing: false));
      await tester.pump();
      final pausedHeight = tester.getSize(firstBar).height;
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.getSize(firstBar).height, pausedHeight);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'room music plays without taking space below chat in $language',
      (tester) async {
        tester.view.physicalSize = const Size(1170, 2532);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        final player = _RecordingAudioPlayer();
        final audio = RoomMusicAudioController(playerFactory: () => player);
        addTearDown(audio.dispose);
        final base = MockRepository().rooms()[1];
        final room = Room(
          id: base.id,
          name: base.name,
          numericId: base.numericId,
          language: base.language,
          memberCount: base.memberCount,
          members: base.members,
          seats: base.seats,
          music: const RoomMusic(
            source: 'library',
            playing: true,
            positionMs: 0,
            changedAtMs: 0,
            serverTimeMs: 0,
            receivedAtMs: 0,
            track: RoomMusicTrack(
              id: 1,
              titleEn: 'Track',
              titleAr: 'مقطع',
              url: 'https://example.com/track.mp3',
            ),
          ),
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: RoomMusicAudioScope(
              controller: audio,
              child: RoomScreen(room: room),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final chat = find.byKey(const ValueKey('room-chat-panel'));
        final controls = find.byKey(const ValueKey('room-music-button'));
        expect(player.resumes, 1);
        expect(find.byType(RoomMusicEqualizer), findsNothing);
        expect(find.text(language == 'ar' ? 'مقطع' : 'Track'), findsNothing);
        expect(
          tester
              .getSize(find.byKey(const ValueKey('room-chat-composer')))
              .height,
          lessThanOrEqualTo(44),
        );
        expect(tester.getSize(controls).height, lessThanOrEqualTo(54));
        expect(
          tester.getTopLeft(controls).dy - tester.getBottomLeft(chat).dy,
          inInclusiveRange(0.0, 16.0),
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(milliseconds: 500));
      },
    );

    testWidgets(
      'YouTube dock stays compact, draggable and closable in $language',
      (tester) async {
        var closed = false;
        var dragged = false;
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Center(
                child: RoomYoutubeDock(
                  onDismiss: () => closed = true,
                  onDrag: (_) => dragged = true,
                  child: const ColoredBox(color: Colors.black),
                ),
              ),
            ),
          ),
        );
        final dock = find.byType(RoomYoutubeDock);
        expect(tester.getSize(dock), const Size(200, 232));
        await tester.drag(
          find.byKey(const ValueKey('room-music-youtube-drag')),
          const Offset(45, 20),
        );
        await tester.pump();
        expect(dragged, isTrue);
        await tester.tap(
          find.byKey(const ValueKey('room-music-youtube-close')),
        );
        expect(closed, isTrue);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
