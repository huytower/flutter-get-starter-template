import 'dart:convert';

import 'package:domain_features/features/firestore/financial_command_outbox.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final operation = {
    'kind': 'saveTransactions',
    'records': [
      {'id': 'coffee', 'amount': 50000},
    ],
  };
  test('restart retains request identity, revision and proposal', () async {
    String? persisted;
    final box = FinancialCommandOutbox(
      encoded: null,
      ownerId: 'A',
      persist: (value) async => persisted = value,
    );
    await box.adopt({'revision': 4});
    final first = await box.enqueue(
      operation,
      proposal: {
        'transactions/coffee': {'amount': 50000},
      },
    );
    final restarted = FinancialCommandOutbox(
      encoded: persisted,
      ownerId: 'A',
      persist: (value) async => persisted = value,
    );
    expect(restarted.entries.single.id, first.id);
    expect(restarted.entries.single.request['expectedRevision'], 4);
    expect(restarted.entries.single.proposal['transactions/coffee'], {
      'amount': 50000,
    });
    expect(
      () => FinancialCommandOutbox(
        encoded: persisted,
        ownerId: 'B',
        persist: (_) async {},
      ),
      throwsStateError,
    );
  });

  test('a failed durable enqueue cannot be submitted from memory', () async {
    var fail = false;
    final box = FinancialCommandOutbox(
      encoded: null,
      ownerId: 'A',
      persist: (_) async {
        if (fail) throw StateError('disk full');
      },
    );
    await box.adopt({'revision': 0});
    fail = true;
    await expectLater(box.enqueue(operation), throwsStateError);
    expect(box.entries, isEmpty);
  });

  test(
    'accepted response is durable before acknowledgement; restart can reapply',
    () async {
      String? persisted;
      final box = FinancialCommandOutbox(
        encoded: null,
        ownerId: 'A',
        persist: (value) async => persisted = value,
      );
      await box.adopt({'revision': 2});
      final entry = await box.enqueue(operation);
      await box.complete(entry.id, {'status': 'accepted', 'revision': 3});
      final restarted = FinancialCommandOutbox(
        encoded: persisted,
        ownerId: 'A',
        persist: (_) async {},
      );
      expect(restarted.entries.single.hasAccepted, isTrue);
      expect(restarted.revision, 3);
      await restarted.acknowledgeAccepted(entry.id);
      expect(restarted.entries, isEmpty);
    },
  );

  test(
    'business rejection preserves content and prevents silent rebase/retry',
    () async {
      String? persisted;
      final box = FinancialCommandOutbox(
        encoded: null,
        ownerId: 'A',
        persist: (value) async => persisted = value,
      );
      await box.adopt({'revision': 2});
      final entry = await box.enqueue(operation);
      await box.complete(entry.id, {
        'status': 'rejected',
        'code': 'period-closed',
        'revision': 4,
      });
      expect(
        jsonDecode(persisted!)['entries'][0]['request']['operation'],
        operation,
      );
      await expectLater(box.enqueue(operation), throwsStateError);
      await expectLater(box.adopt({'revision': 4}), throwsStateError);
      expect(box.revision, 2);
      await box.dismissRejected(entry.id);
      await box.adopt({'revision': 4});
      expect(box.revision, 4);
    },
  );

  test('same operation ID cannot acquire a different payload', () async {
    final box = FinancialCommandOutbox(
      encoded: null,
      ownerId: 'A',
      persist: (_) async {},
    );
    await box.adopt({'revision': 0});
    await box.enqueue(operation, operationId: 'same');
    await expectLater(
      box.enqueue({'kind': 'undo', 'id': 'close'}, operationId: 'same'),
      throwsStateError,
    );
    expect(box.entries.length, 1);
  });

  test(
    'failed result persistence leaves the original pending identity',
    () async {
      var fail = false;
      final box = FinancialCommandOutbox(
        encoded: null,
        ownerId: 'A',
        persist: (_) async {
          if (fail) throw StateError('disk full');
        },
      );
      await box.adopt({'revision': 0});
      final entry = await box.enqueue(operation);
      fail = true;
      await expectLater(
        box.complete(entry.id, {'status': 'accepted', 'revision': 1}),
        throwsStateError,
      );
      expect(box.revision, 0);
      expect(box.entries.single.hasPending, isTrue);
    },
  );
}
