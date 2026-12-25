import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_play/widgets/blurred_network_image.dart';

void main() {
  testWidgets('network image fills its slot with a blurred placeholder first', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox.square(
              dimension: 90,
              child: BlurredNetworkImage(
                url: 'https://example.invalid/avatar.png',
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.byType(BlurredImagePlaceholder), findsOneWidget);
    expect(
      tester.getSize(find.byType(BlurredImagePlaceholder)),
      const Size(90, 90),
    );
  });
}
