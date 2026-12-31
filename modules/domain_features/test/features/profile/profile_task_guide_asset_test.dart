import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';

import '../../store_shots/store_shot_env.dart';

void main() {
  testWidgets('guide fonts load without the optional SDK font cache', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final bundledFont = File(
        '../theme/assets/fonts/PlusJakartaSans-Variable.ttf',
      );
      final directory = await Directory.systemTemp.createTemp('guide_fonts');
      final missingFont = File('${directory.path}/missing.ttf');
      try {
        await IOOverrides.runZoned(
          loadStoreShotFonts,
          createFile: (path) =>
              path == bundledFont.path ? bundledFont : missingFont,
        );
      } finally {
        await directory.delete();
      }
    });
    expect(tester.takeException(), isNull);
  });

  for (final name in ['investment', 'expense', 'liability']) {
    final file = File('../../assets/lottie/first_${name}_guide.json');
    testWidgets('$name walkthrough renders every scene', (tester) async {
      tester.view.physicalSize = const Size(432, 940);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(loadStoreShotFonts);
      final composition = (await tester.runAsync(
        () => FileLottie(file).load(),
      ))!;
      expect(composition.images, isNotEmpty);
      for (final image in composition.images.values) {
        expect(image.loadedImage, isNotNull, reason: image.id);
      }
      final frames = name == 'investment'
          ? [0, 100, 200, 320, 440, 540, 680, 767]
          : name == 'liability'
          ? [0, 100, 180, 300, 400, 580, 659]
          : [0, 120, 240, 360, 480];
      for (final frame in frames) {
        await tester.pumpWidget(
          MaterialApp(
            home: RepaintBoundary(
              key: const Key('frame'),
              child: Lottie(
                composition: composition,
                controller: AlwaysStoppedAnimation<double>(
                  (frame / composition.endFrame).clamp(0, 1),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Frame $frame');
        final preview = Platform.environment['PROFILE_GUIDE_PREVIEW'];
        if (preview != null) {
          await tester.runAsync(() async {
            Directory(preview).createSync(recursive: true);
            final boundary = tester.renderObject<RenderRepaintBoundary>(
              find.byKey(const Key('frame')),
            );
            final image = await boundary.toImage();
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            File(
              '$preview/$name-$frame.png',
            ).writeAsBytesSync(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
      }
    });

    if (name == 'expense') continue;
    test('$name tap pointers land at the center of their focus rectangle', () {
      final guide = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      final layers = (guide['layers'] as List).cast<Map<String, dynamic>>();
      for (final pointer in layers.where(
        (layer) => (layer['nm'] as String).endsWith(' touch pointer'),
      )) {
        final label = (pointer['nm'] as String).replaceFirst(
          ' touch pointer',
          '',
        );
        final focus = layers.singleWhere(
          (layer) => layer['nm'] == '$label focus',
        );
        final ripple = layers.singleWhere(
          (layer) => layer['nm'] == '$label ripple',
        );
        final center = focus['shapes'][0]['p']['k'];
        final landing = (pointer['ks']['p']['k'] as List).last['s'];
        expect(landing.sublist(0, 2), center, reason: label);
        expect(ripple['ks']['p']['k'].sublist(0, 2), center, reason: label);
      }
    });
  }
}
