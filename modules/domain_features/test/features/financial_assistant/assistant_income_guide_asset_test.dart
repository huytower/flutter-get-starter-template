import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';

void main() {
  testWidgets('Assistant income guide loads and renders every scene', (
    tester,
  ) async {
    final composition = (await tester.runAsync(() async {
      final bytes = await File(
        '../../assets/lottie/assistant_income_guide.json',
      ).readAsBytes();
      return LottieComposition.fromBytes(bytes);
    }))!;
    expect(composition.duration, const Duration(seconds: 13));
    expect(composition.bounds.width, 432);
    expect(composition.bounds.height, 940);
    expect(composition.markers.length, 7);
    for (final frame in [0, 105, 210, 315, 420, 570, 660, 779]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 216,
              height: 470,
              child: Lottie(
                composition: composition,
                controller: AlwaysStoppedAnimation<double>(frame / 780),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Frame $frame');
    }
  });
}
