import 'dart:io';
import 'dart:ui' as ui;

import 'package:bridge/src/widgets/account_cleanup_art.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';

class _CleanupBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key == AccountCleanupArt.asset) {
      final bytes = await File('../../$key').readAsBytes();
      return ByteData.sublistView(bytes);
    }
    return rootBundle.load(key);
  }
}

void main() {
  final bundle = _CleanupBundle();
  late LottieComposition composition;

  Future<void> load(WidgetTester tester) async {
    composition = (await tester.runAsync(
      () => AssetLottie(AccountCleanupArt.asset, bundle: bundle).load(),
    ))!;
  }

  Future<void> show(
    WidgetTester tester, {
    int completedSteps = 0,
    bool hasFailed = false,
    bool reducedMotion = false,
  }) async {
    await tester.pumpWidget(
      DefaultAssetBundle(
        bundle: bundle,
        child: MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reducedMotion),
            child: Center(
              child: SizedBox(
                width: 90,
                height: 100,
                child: AccountCleanupArt(
                  completedSteps: completedSteps,
                  hasFailed: hasFailed,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  AnimationController controller(WidgetTester tester) =>
      tester.widget<LottieBuilder>(find.byType(LottieBuilder)).controller!
          as AnimationController;

  testWidgets(
    'loading loops, failure freezes, retry resumes, completion stops',
    (tester) async {
      await load(tester);
      await show(tester);
      final animation = controller(tester);
      expect(animation.isAnimating, isTrue);
      await tester.pump(const Duration(milliseconds: 700));
      final progress = animation.value;
      expect(progress, greaterThan(0));
      await show(tester, completedSteps: 1, hasFailed: true);
      expect(animation.isAnimating, isFalse);
      await tester.pump(const Duration(seconds: 1));
      expect(animation.value, progress);
      await show(tester, completedSteps: 1);
      expect(animation.isAnimating, isTrue);
      await tester.pump(const Duration(seconds: 3));
      expect(animation.value, lessThan(composition.markers.first.end));
      await show(tester, completedSteps: 3);
      expect(animation.isAnimating, isFalse);
      expect(animation.value, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('reduced motion has no ticker and completion is immediate', (
    tester,
  ) async {
    await load(tester);
    await show(tester);
    expect(controller(tester).isAnimating, isTrue);
    await show(tester, reducedMotion: true);
    expect(controller(tester).isAnimating, isFalse);
    expect(controller(tester).value, 0);
    await show(tester, completedSteps: 3, reducedMotion: true);
    expect(controller(tester).value, 1);
    expect(controller(tester).isAnimating, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'embedded material images render through throw, entry and inside',
    (tester) async {
      await load(tester);
      expect(composition.images.length, 4);
      expect(
        composition.images.values.every((image) => image.loadedImage != null),
        isTrue,
      );
      expect(composition.bounds.width, 300);
      expect(composition.bounds.height, 400);
      expect(composition.frameRate, 30);
      expect(composition.duration, const Duration(milliseconds: 3400));
      expect(
        composition.markers.map((marker) => marker.name),
        containsAll([
          'loading',
          'complete',
          'throw_apex',
          'mouth_entry',
          'paper_inside',
        ]),
      );
      final boundaryKey = GlobalKey();
      final rendered = <List<int>>[];
      for (final frame in [0, 15, 32, 48, 84, 101]) {
        await tester.pumpWidget(
          Center(
            child: RepaintBoundary(
              key: boundaryKey,
              child: SizedBox(
                width: 300,
                height: 400,
                child: Lottie(
                  composition: composition,
                  controller: AlwaysStoppedAnimation(frame / 102),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        final boundary =
            boundaryKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final bytes = (await tester.runAsync(() async {
          final image = await boundary.toImage();
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          image.dispose();
          return data!.buffer.asUint8List();
        }))!;
        rendered.add(bytes);
        // Optional local review output, outside the application bundle.
        final previewDirectory =
            Platform.environment['CLEANUP_PREVIEW_DIRECTORY'];
        if (previewDirectory != null) {
          await tester.runAsync(() async {
            await Directory(previewDirectory).create(recursive: true);
            await File(
              '$previewDirectory/frame_$frame.png',
            ).writeAsBytes(bytes);
          });
        }
        expect(tester.takeException(), isNull, reason: 'Frame $frame');
      }
      expect(rendered[0], isNot(orderedEquals(rendered[1])));
      expect(rendered[1], isNot(orderedEquals(rendered[2])));
      expect(rendered[2], isNot(orderedEquals(rendered[3])));
      expect(rendered[4], orderedEquals(rendered[5]));
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
