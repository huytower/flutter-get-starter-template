import 'dart:async';

import 'package:domain_features/core/domain/services/financial_write_batch.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'uploader waits for nested reconciliation writes and releases after failure',
    () async {
      final batch = FinancialWriteBatch();
      final release = Completer<void>();
      var hasUploaded = false;
      final writing = batch.run(() async {
        await batch.run(() => release.future);
        throw StateError('local write failed');
      });
      final failure = expectLater(writing, throwsStateError);
      final uploading = batch.finished.then((_) => hasUploaded = true);
      await Future<void>.delayed(Duration.zero);
      expect(hasUploaded, isFalse);
      release.complete();
      await failure;
      await uploading;
      expect(hasUploaded, isTrue);
      await batch.run(() async {});
      await batch.finished;
    },
  );
}
