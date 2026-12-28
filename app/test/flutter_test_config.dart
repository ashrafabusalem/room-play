import 'dart:async';

import 'package:room_play/features/rooms/room_gift_sound.dart';

/// Tests have no audio plugin, so gifts stay silent unless a test asks.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  RoomGiftSound.playerFactory = () => throw UnsupportedError('no audio here');
  await testMain();
}
