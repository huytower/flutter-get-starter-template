import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_flutter_template/main.dart' as app;

void main() {
  testWidgets('a crash log path error shows the bootstrap fallback', (
    tester,
  ) async {
    var hasInitialized = false;
    await app.runBootstrap(() async => hasInitialized = true, () async {
      expect(hasInitialized, isTrue);
      await Future<void>.value();
      throw StateError('Crash log path unavailable');
    });
    await tester.pump();

    expect(find.byType(CcErrorPage), findsOneWidget);
    expect(
      tester.widget<CcErrorPage>(find.byType(CcErrorPage)).message,
      contains('Crash log path unavailable'),
    );
  });
}
