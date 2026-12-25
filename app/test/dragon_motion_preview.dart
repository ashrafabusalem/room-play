import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:image/image.dart' as img;
import 'package:room_play/features/rooms/room_dragon_painter.dart';

import 'dragon_gift_test.dart' show loadDragonPortrait, loadDragonFire;

void main() {
  testWidgets('Export the full dragon sequence for review', (t) async {
    await t.runAsync(() async {
      final dragon = await loadDragonPortrait(), fire = await loadDragonFire();
      final gif = img.GifEncoder(dither: img.DitherKernel.none);
      const size = Size(288, 608);
      for (int i = 0; i < 120; i++) {
        final recorder = ui.PictureRecorder();
        final c = Canvas(recorder);
        c.drawColor(const Color(0xff14172b), BlendMode.src);
        final t = i / 120;
        RoomDragonPainter(t, dragon: dragon, fire: fire).paint(c, size);
        if (t > .78) {
          c.drawColor(
            const Color(0xff14172b).withValues(alpha: (t - .78) / .22),
            BlendMode.srcOver,
          );
        }
        final picture = recorder.endRecording();
        final frame = await picture.toImage(288, 608);
        picture.dispose();
        final bytes = await frame.toByteData();
        final raster = img.Image.fromBytes(
          width: 288,
          height: 608,
          bytes: bytes!.buffer,
          numChannels: 4,
        );
        frame.dispose();
        gif.addFrame(raster, duration: i % 3 == 0 ? 6 : 7);
      }
      dragon.dispose();
      fire.dispose();
      await File('../outputs/Room-Play-dragon-v125.gif')
          .writeAsBytes(gif.finish()!);
    });
  });
}
