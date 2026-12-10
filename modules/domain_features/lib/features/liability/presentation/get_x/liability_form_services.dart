import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:domain_features/core/domain/entities/category_entity.dart';
import 'package:domain_features/core/domain/entities/liability_entity.dart';
import 'package:injectable/injectable.dart';
import 'package:multiple_result/multiple_result.dart';

import '../../../category/domain/usecases/get_categories_usecase.dart';
import '../../../profile/domain/entities/profile_settings_entity.dart';
import '../../../profile/domain/usecases/get_profile_settings_usecase.dart';
import '../../domain/entities/liability_balance_entity.dart';
import '../../domain/usecases/get_liability_balances_usecase.dart';
import '../../domain/usecases/record_liability_payment_usecase.dart';

/// What the borrow and lend forms read and write beyond the form itself: the
/// profile settings, the liabilities and categories on offer, the payment, and
/// the onboarding guideline.
@injectable
class LiabilityFormServices {
  LiabilityFormServices(
    this._getProfileSettings,
    this._getBalances,
    this._getCategories,
    this._recordPayment,
    this.guideline,
  );

  final GetProfileSettingsUseCase _getProfileSettings;
  final GetLiabilityBalancesUseCase _getBalances;
  final GetCategoriesUseCase _getCategories;
  final RecordLiabilityPaymentUseCase _recordPayment;
  final GuidelineProvider guideline;

  Future<ProfileSettingsEntity> profileSettings() => _getProfileSettings();

  Future<Result<List<LiabilityBalanceEntity>, CcFailure>> balances() =>
      _getBalances();

  Future<Result<List<CategoryEntity>, CcFailure>> categories() =>
      _getCategories();

  Future<Result<LiabilityEntity, CcFailure>> recordPayment(
    RecordLiabilityPaymentParams params,
  ) => _recordPayment(params);
}
