import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:injectable/injectable.dart';
import 'package:multiple_result/multiple_result.dart';

import '../repositories/auth_repository.dart';

@lazySingleton
class DeleteAccountUseCase {
  final AuthRepository _repository;

  DeleteAccountUseCase(this._repository);

  /// See [AuthRepository.deleteAccount] for when [beforeDelete] runs.
  Future<Result<Unit, CcFailure>> call({
    Future<void> Function()? beforeDelete,
  }) async {
    final result = await _repository.deleteAccount(beforeDelete: beforeDelete);
    final outcome = result.isSuccess()
        ? 'deleted'
        : 'failed (${result.tryGetError()?.runtimeType})';
    '[DeleteAccount] use case: $outcome'.Log('DeleteAccountUseCase');
    return result;
  }
}
