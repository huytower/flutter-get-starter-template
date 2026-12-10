import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:domain_features/features/firestore/guest_login_prompt_service.dart';
import 'package:flutter/widgets.dart';
import 'package:injectable/injectable.dart';
import 'package:multiple_result/multiple_result.dart';

import '../../../profile/domain/entities/profile_settings_entity.dart';
import '../../../profile/domain/usecases/get_profile_settings_usecase.dart';
import '../../domain/usecases/create_transaction_usecase.dart';
import '../../domain/usecases/update_transaction_usecase.dart';

/// What the expense and income forms use to save: create or update the
/// transaction, read the profile settings, and offer a guest to sign in.
@injectable
class TransactionSaver {
  TransactionSaver(
    this._create,
    this._update,
    this._getProfileSettings,
    this._guestPrompt,
  );

  final CreateTransactionUseCase _create;
  final UpdateTransactionUseCase _update;
  final GetProfileSettingsUseCase _getProfileSettings;
  final GuestLoginPromptService _guestPrompt;

  Future<ProfileSettingsEntity> profileSettings() => _getProfileSettings();

  Future<Result<TransactionEntity, CcFailure>> create(
    CreateTransactionParams params,
  ) => _create(params);

  Future<Result<TransactionEntity, CcFailure>> update(
    UpdateTransactionParams params,
  ) => _update(params);

  Future<void> offerSignIn(BuildContext context) =>
      _guestPrompt.maybeShow(context);
}
