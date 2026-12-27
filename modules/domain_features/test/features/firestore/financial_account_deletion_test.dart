import 'package:cloud_functions/cloud_functions.dart';
import 'package:domain_features/core/data/sync/financial_account_deletion.dart';
import 'package:domain_features/core/data/sync/financial_command_remote.dart';
import 'package:flutter_test/flutter_test.dart';

class _Remote extends Fake implements FinancialCommandRemote {
  Map<String, dynamic>? value;
  @override
  Future<Map<String, dynamic>?> state(String userId) async => value;
}

class _Functions extends Fake implements FirebaseFunctions {
  final callable = _Callable();
  @override
  HttpsCallable httpsCallable(String name, {HttpsCallableOptions? options}) {
    expect(name, 'deleteFinancialAccountData');
    return callable;
  }
}

class _Callable extends Fake implements HttpsCallable {
  Object? received;
  String status = 'deleted';
  @override
  Future<HttpsCallableResult<T>> call<T>([dynamic parameters]) async {
    received = parameters;
    return _Result<T>({'status': status} as T);
  }
}

class _Result<T> extends Fake implements HttpsCallableResult<T> {
  _Result(this.data);
  @override
  final T data;
}

void main() {
  test(
    'legacy deletion stays on its existing path; migrated and deleting use authenticated server workflow',
    () async {
      final remote = _Remote(), functions = _Functions();
      final deletion = FinancialAccountDeletion(remote, functions);
      expect(await deletion.deleteIfMigrated('A'), isFalse);
      expect(functions.callable.received, isNull);
      for (final status in ['active', 'deleting']) {
        remote.value = {'status': status};
        expect(await deletion.deleteIfMigrated('A'), isTrue);
        expect(functions.callable.received, {'expectedUid': 'A'});
      }
    },
  );
  test(
    'missing server acknowledgement prevents native Auth deletion',
    () async {
      final remote = _Remote()..value = {'status': 'active'};
      final functions = _Functions();
      functions.callable.status = 'pending';
      await expectLater(
        FinancialAccountDeletion(remote, functions).deleteIfMigrated('A'),
        throwsStateError,
      );
    },
  );
}
