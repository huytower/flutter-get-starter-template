import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/features/profile/presentation/widgets/profile_sign_in_reminder.dart';
// Loads the real strings without the EasyLocalization widget and its storage.
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:message/export_message.dart';

import '../../adaptive/adaptive_test_devices.dart';

void main() {
  const body = 'Bạn vẫn dùng được ứng dụng';
  var tapped = 0;
  var dismissed = 0;

  setUpAll(() async {
    const locale = Locale('vi');
    final strings = await const CodegenLoader().load('', locale);
    Localization.load(locale, translations: Translations(strings!));
  });

  setUp(() => tapped = dismissed = 0);

  Future<void> pump(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: ProfileSignInReminder(
            onTap: () => tapped++,
            onDismiss: () => dismissed++,
          ),
        ),
      ),
    ),
  );

  final details = find.textContaining(body, findRichText: true);

  testWidgets('starts collapsed; a tap opens it, the next goes to login', (
    tester,
  ) async {
    await pump(tester);
    expect(details, findsNothing);

    await tester.tap(find.byType(ProfileSignInReminder));
    await tester.pumpAndSettle();
    expect(details, findsOneWidget);
    expect(tapped, 0);

    await tester.tap(details);
    expect(tapped, 1);
  });

  testWidgets('the chevron closes it again and the cross dismisses it', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.byIcon(Icons.keyboard_arrow_down_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.keyboard_arrow_up_rounded));
    await tester.pumpAndSettle();
    expect(details, findsNothing);

    await tester.tap(find.byIcon(Icons.close_rounded));
    expect(dismissed, 1);
    expect(tapped, 0);
  });

  group('open on every window', () {
    for (final window in [
      ...CcReferenceWindows.portrait,
      ...CcReferenceWindows.landscape,
    ]) {
      testWidgets(window.toString(), (tester) async {
        setTestDevice(tester, window);
        await pump(tester);
        await tester.tap(find.byIcon(Icons.keyboard_arrow_down_rounded));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      });
    }
  });
}
