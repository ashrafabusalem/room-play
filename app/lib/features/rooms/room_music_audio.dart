import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';

import '../../data/models.dart';

/// One library-audio player for the signed-in app session. Room pages and the
/// minimized bubble may come and go without replacing its audio source.
class RoomMusicAudioController {
  RoomMusicAudioController({AudioPlayer Function()? playerFactory})
    : _playerFactory = playerFactory ?? AudioPlayer.new;

  final AudioPlayer Function() _playerFactory;
  AudioPlayer? _player;
  RoomMusic? _requestedMusic;
  bool _requestedEnabled = true;
  String? _sourceKey;
  int? _revision;
  int? _changedAtMs;
  bool _playing = false;
  bool _disposed = false;
  int _listeners = 0;
  Timer? _idleTimer;
  Future<void> _pending = Future<void>.value();

  void retain() {
    _idleTimer?.cancel();
    _listeners++;
  }

  void release() {
    if (_listeners == 0) return;
    _listeners--;
    if (_listeners != 0) return;
    // A route hand-off can remove the old widget a frame before adding the
    // new one. Do not stop the audio during that brief gap.
    _idleTimer?.cancel();
    _idleTimer = Timer(const Duration(milliseconds: 500), () {
      if (_listeners == 0) unawaited(stop());
    });
  }

  Future<void> sync(RoomMusic music, {required bool enabled}) {
    if (_disposed || music.source != 'library') return Future<void>.value();
    _idleTimer?.cancel();
    _requestedMusic = music;
    _requestedEnabled = enabled;
    return _queue(_apply);
  }

  Future<void> _apply() async {
    final music = _requestedMusic;
    final url = music?.track?.url;
    if (music == null || url == null || url.isEmpty) return;
    try {
      final player = _player ??= _playerFactory();
      final sourceKey = '${music.identity}:$url';
      final sourceChanged = _sourceKey != sourceKey;
      if (sourceChanged) {
        if (_sourceKey != null) await player.stop();
        await player.setReleaseMode(ReleaseMode.stop);
        await player.setSourceUrl(url);
        _sourceKey = sourceKey;
        _revision = null;
        _playing = false;
      }
      final revisionChanged =
          _revision != music.revision || _changedAtMs != music.changedAtMs;
      final shouldPlay = music.playing && _requestedEnabled;
      if (revisionChanged || (shouldPlay && !_playing)) {
        await player.seek(Duration(milliseconds: music.currentPositionMs()));
      }
      if (shouldPlay && !_playing) {
        await player.resume();
      } else if (!shouldPlay && _playing) {
        await player.pause();
      }
      _revision = music.revision;
      _changedAtMs = music.changedAtMs;
      _playing = shouldPlay;
    } catch (_) {
      // The room UI remains usable if a track URL is temporarily unavailable.
    }
  }

  Future<void> stop() {
    _idleTimer?.cancel();
    _requestedMusic = null;
    return _queue(() async {
      final player = _player;
      _player = null;
      _sourceKey = null;
      _revision = null;
      _changedAtMs = null;
      _playing = false;
      if (player == null) return;
      try {
        await player.stop();
      } catch (_) {}
      try {
        await player.dispose();
      } catch (_) {}
    });
  }

  Future<void> _queue(Future<void> Function() operation) {
    _pending = _pending.then((_) => operation());
    return _pending;
  }

  void dispose() {
    _disposed = true;
    _idleTimer?.cancel();
    unawaited(stop());
  }
}

class RoomMusicAudioScope extends InheritedWidget {
  const RoomMusicAudioScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final RoomMusicAudioController controller;

  static RoomMusicAudioController? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<RoomMusicAudioScope>()
      ?.controller;

  @override
  bool updateShouldNotify(RoomMusicAudioScope oldWidget) =>
      controller != oldWidget.controller;
}
