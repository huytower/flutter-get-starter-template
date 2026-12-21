import 'package:flutter_test/flutter_test.dart';

import '../../support/quick_entry_voice_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final kind in VoiceForm.values) {
    test('$kind drops private draft fields when its account ends', () async {
      final form = voiceForm(
        kind,
        FakeSpeechRecognizer(),
        FakeQuickEntryParser(const []),
        FakeNavigationBar(),
      );
      addTearDown(form.onClose);
      form.noteController.text = 'Account A private draft';
      form.amountStr.value = '125000';
      form.selectedWalletId.value = 'account-A-wallet';
      form.currencyCode.value = 'VND';
      form.quickEntry.quickEntryController.text = 'Account A input';
      final revision = form.accountRevision;
      form.clearForAccount();
      await Future<void>.delayed(Duration.zero);
      expect(form.noteController.text, isEmpty);
      expect(form.amountStr.value, '0');
      expect(form.selectedWalletId.value, isNull);
      expect(form.currencyCode.value, 'USD');
      expect(form.quickEntry.quickEntryController.text, isEmpty);
      expect(form.accountRevision, greaterThan(revision));
    });
  }
}
