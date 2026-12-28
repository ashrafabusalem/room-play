import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:image/image.dart' as img;
import 'package:room_play/features/rooms/room_animal_effect.dart';

import 'package:flutter/services.dart';

void main() {
  testWidgets('Export the full animal sequence for review', (t) async {
    await t.runAsync(() async {
      final data = await rootBundle.load(AnimalEffect.artwork.assetName);
      final codec = await ui.instantiateImageCodec(Uint8List.sublistView(data));
      final atlas = (await codec.getNextFrame()).image;
      codec.dispose();
      final gif = img.GifEncoder(dither: img.DitherKernel.none);
      const size = Size(288, 608);
      for (int i = 0; i < 60 * AnimalGift.values.length; i++) {
        final recorder = ui.PictureRecorder();
        final c = Canvas(recorder);
        c.drawColor(const Color(0xff14172b), BlendMode.src);
        final t = i % 60 / 60;
        AnimalPainter(
          atlas,
          AnimalGift.values[i ~/ 60],
          t,
          false,
          false,
        ).paint(c, size);
        if (t > .78) {
          c.drawColor(
            const Color(0xff14172b).withValues(alpha: (t - .78) / .22),
            BlendMode.srcOver,
          );
        }
        final picture = recorder.endRecording();
        final frame = await picture.toImage(288, 608);
        picture.dispose();
        if (i % 60 == 30) {
          await File('../outputs/v126-${i ~/ 60}.png').writeAsBytes(
            (await frame.toByteData(format: ui.ImageByteFormat.png))!.buffer
                .asUint8List(),
          );
        }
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
      atlas.dispose();
      await File('../outputs/Room-Play-animals-v126.gif')
          .writeAsBytes(gif.finish()!);
    });
  });
}
