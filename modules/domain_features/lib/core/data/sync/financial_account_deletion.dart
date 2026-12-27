import 'package:cloud_functions/cloud_functions.dart';
import 'package:injectable/injectable.dart';

import 'financial_command_remote.dart';

@lazySingleton
class FinancialAccountDeletion {
  FinancialAccountDeletion(this._remote, this._functions);

  final FinancialCommandRemote _remote;
  final FirebaseFunctions _functions;

  /// A deletion fence also counts as migrated, allowing an interrupted retry.
  Future<bool> deleteIfMigrated(String ownerId) async {
    if (await _remote.state(ownerId) == null) return false;
    final result = await _functions
        .httpsCallable('deleteFinancialAccountData')
        .call<Map<String, dynamic>>({'expectedUid': ownerId});
    if (result.data['status'] != 'deleted') {
      throw StateError('Account data deletion was not confirmed');
    }
    return true;
  }
}
