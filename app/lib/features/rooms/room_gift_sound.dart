import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'room_video_gift.dart';

/// The sound of one video gift, made to last exactly as long as its clip.
class RoomGiftSound {
  RoomGiftSound(this.gift);

  final VideoGift gift;

  @visibleForTesting
  static AudioPlayer Function() playerFactory = AudioPlayer.new;

  /// Plays over room music instead of pausing it.
  static final _mixed = AudioContext(
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.media,
      audioFocus: AndroidAudioFocus.none,
    ),
    iOS: AudioContextIOS(options: const {AVAudioSessionOptions.mixWithOthers}),
  );

  AudioPlayer? _player;
  bool _started = false;
  bool _held = false;
  bool _stopped = false;

  Future<void> start() => _quietly(() async {
    final player = _player = playerFactory();
    await player.setAudioContext(_mixed);
    await player.setReleaseMode(ReleaseMode.stop);
    await player.setSourceAsset(gift.sound);
    if (_stopped) return;
    _started = true;
    if (!_held) await player.resume();
  });

  /// Waits while a slow phone's picture catches up, so the roar still lands
  /// with the open mouth.
  void hold(bool waiting) {
    _held = waiting;
    final player = _player;
    // Resuming a finished sound would play it all over again.
    if (!_started || _stopped || player?.state == PlayerState.completed) return;
    _quietly(() => waiting ? player!.pause() : player!.resume());
  }

  void stop() {
    if (_stopped) return;
    _stopped = true;
    final player = _player;
    if (player != null) _quietly(player.dispose);
  }

  /// A phone that cannot play the sound still shows the gift.
  Future<void> _quietly(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {}
  }
}
