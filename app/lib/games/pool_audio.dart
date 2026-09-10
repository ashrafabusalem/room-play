import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

/// Short original synthesized impact sounds, preloaded before play.
class PoolAudio {
  final _players = <AudioPlayer>[];
  bool _ready = false, _disposed = false;
  int _next = 0;
  DateTime _last = DateTime(2000);
  Future<void> init() async {
    try {
      for (var i = 0; i < 3; i++) {
        if (_disposed) return;
        final p = AudioPlayer();
        _players.add(p);
        await p.setReleaseMode(ReleaseMode.stop);
        await p.setSource(BytesSource(_wav(i == 2)));
      }
      _ready = true;
    } catch (_) {
      /* Audio availability never interrupts the game. */
    }
  }

  Future<void> play(double strength, {bool pocket = false}) async {
    if (!_ready ||
        _disposed ||
        (!pocket && DateTime.now().difference(_last).inMilliseconds < 65)) {
      return;
    }
    _last = DateTime.now();
    try {
      final p = _players[pocket ? 2 : _next++ % 2];
      await p.setVolume(strength.clamp(.08, .8));
      await p.seek(Duration.zero);
      await p.resume();
    } catch (_) {
      /* Optional sound. */
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    _ready = false;
    for (final p in _players) {
      await p.dispose();
    }
  }

  static Uint8List _wav(bool pocket) {
    const rate = 22050;
    final samples = (rate * (pocket ? .18 : .07)).round();
    final bytes = ByteData(44 + samples * 2);
    void chars(int offset, String s) {
      for (var i = 0; i < s.length; i++) {
        bytes.setUint8(offset + i, s.codeUnitAt(i));
      }
    }

    chars(0, 'RIFF');
    bytes.setUint32(4, 36 + samples * 2, Endian.little);
    chars(8, 'WAVE');
    chars(12, 'fmt ');
    bytes.setUint32(16, 16, Endian.little);
    bytes.setUint16(20, 1, Endian.little);
    bytes.setUint16(22, 1, Endian.little);
    bytes.setUint32(24, rate, Endian.little);
    bytes.setUint32(28, rate * 2, Endian.little);
    bytes.setUint16(32, 2, Endian.little);
    bytes.setUint16(34, 16, Endian.little);
    chars(36, 'data');
    bytes.setUint32(40, samples * 2, Endian.little);
    final random = math.Random(31);
    for (var i = 0; i < samples; i++) {
      final t = i / rate;
      final frequency = pocket ? 130 : 1450;
      final value =
          (math.sin(2 * math.pi * frequency * t) * .55 +
              (random.nextDouble() * 2 - 1) * .45) *
          math.exp(-t * (pocket ? 24 : 80));
      bytes.setInt16(44 + i * 2, (value * 22000).round(), Endian.little);
    }
    return bytes.buffer.asUint8List();
  }
}
