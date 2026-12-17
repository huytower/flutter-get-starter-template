import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:injectable/injectable.dart';
import 'package:multiple_result/multiple_result.dart';

import '../../../../core/contracts/user_level_provider.dart';
import '../../../liability/domain/entities/liability_balance_entity.dart';
import '../../../liability/domain/usecases/get_liability_balances_usecase.dart';
import '../entities/assistant_operation.dart';

/// The same level/VIP gates and live liability list used by the manual forms.
@injectable
class AssistantAssetCatalog {
  const AssistantAssetCatalog(this._level, this._balances);
  final UserLevelProvider _level;
  final GetLiabilityBalancesUseCase _balances;

  bool allows(String? type) => AssistantOperation.isInvestment(type)
      ? _level.status.canUseInvestment
      : AssistantOperation.isDebt(type) && _level.status.canUseLiability;

  List<String> get allowedTypes =>
      AssistantOperation.assets.where(allows).toList();

  Future<Result<List<LiabilityBalanceEntity>, CcFailure>> liabilities() =>
      _level.status.canUseLiability
      ? _balances()
      : Future.value(const Success([]));
}
