import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// Sets the test window to [window] (at 2x density) for the current test,
/// with its system insets (status bar, cutout) as the view padding.
/// The windows themselves are shared: `CcReferenceWindows` in `cc_sdk_ui`.
void setTestDevice(WidgetTester tester, CcReferenceWindow window) {
  const ratio = 2.0;
  final padding = window.padding;
  tester.view.physicalSize = window.size * ratio;
  tester.view.devicePixelRatio = ratio;
  final insets = FakeViewPadding(
    left: padding.left * ratio,
    top: padding.top * ratio,
    right: padding.right * ratio,
    bottom: padding.bottom * ratio,
  );
  tester.view.padding = insets;
  tester.view.viewPadding = insets;
  addTearDown(tester.view.reset);
}
