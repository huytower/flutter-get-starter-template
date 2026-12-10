import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/features/budget_allocation/presentation/widgets/budget_allocation_header.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:message/export_message.dart';

import '../../adaptive/adaptive_test_devices.dart';

// The header's actions stay clear of a side cutout (a flip phone's cover).
void main() {
  setUpAll(() async {
    final strings = await const CodegenLoader().load('', const Locale('en'));
    Localization.load(const Locale('en'), translations: Translations(strings!));
  });

  for (final window in [
    ...CcReferenceWindows.sideInsets,
    CcReferenceWindows.smallPhone,
  ]) {
    testWidgets('actions fit beside the cutout on $window', (tester) async {
      setTestDevice(tester, window);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              appBar: buildBudgetAllocationHeader(context, onReconcile: () {}),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      final chevron = tester.getRect(find.byIcon(Icons.chevron_right_rounded));
      final safeRight = window.size.width - window.padding.right;
      expect(chevron.right, lessThanOrEqualTo(safeRight));
      expect(find.text('Daily Detail', findRichText: true), findsOneWidget);
    });
  }
}
