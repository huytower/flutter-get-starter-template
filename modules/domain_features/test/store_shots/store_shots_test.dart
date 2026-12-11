// Renders the App Store screenshots from the real pages: STORE_SHOTS=<folder>
// flutter test test/store_shots. Skipped without it.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:domain_features/features/transaction/presentation/pages/transaction_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:theme/export_theme.dart';

import 'store_shot_env.dart';
import 'store_shot_seed.dart';

void main() {
  final out = Platform.environment['STORE_SHOTS'];

  testWidgets('transaction', (tester) async {
    await tester.runAsync(() async {
      await loadStoreShotFonts();
      await loadEnglish();
      await startStoreShotApp();
      await seedStoreShotData();
    });
    tester.view.physicalSize = const Size(402 * 3, 874 * 3);
    tester.view.devicePixelRatio = 3;
    tester.view.padding = const FakeViewPadding(top: 62 * 3, bottom: 34 * 3);
    tester.view.viewPadding = const FakeViewPadding(top: 62 * 3, bottom: 34 * 3);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: createLightTheme(AppStyle.pop),
      home: const RepaintBoundary(key: Key('shot'), child: TransactionPage()),
      builder: (context, child) => DefaultAssetBundle(bundle: StoreShotAssetBundle(), child: child!),
    ));
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.runAsync(() async {
      final b = tester.renderObject(find.byKey(const Key('shot'))) as RenderRepaintBoundary;
      final img = await b.toImage(pixelRatio: 1);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$out/raw_transaction.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }, skip: out == null);
}
