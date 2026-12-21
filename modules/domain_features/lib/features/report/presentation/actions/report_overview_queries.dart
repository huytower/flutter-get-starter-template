import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:injectable/injectable.dart';
import 'package:multiple_result/multiple_result.dart';

import '../../../../core/domain/entities/wallet_entity.dart';
import '../../../wallet/domain/repositories/wallet_repository.dart';
import '../../domain/entities/category_spending_entity.dart';
import '../../domain/entities/financial_runway_entity.dart';
import '../../domain/usecases/get_category_spending_usecase.dart';
import '../../domain/usecases/get_financial_runway_usecase.dart';

@injectable
class ReportOverviewQueries {
  ReportOverviewQueries(this._spending, this._runway, this._wallets);
  final GetCategorySpendingUseCase _spending;
  final GetFinancialRunwayUseCase _runway;
  final WalletRepository _wallets;

  Future<Result<List<WalletEntity>, CcFailure>> wallets() =>
      _wallets.getWallets();
  Future<Result<FinancialRunwayEntity, CcFailure>> runway() => _runway();
  Future<Result<List<CategorySpendingEntity>, CcFailure>> spending({
    required DateTime start,
    required DateTime end,
    String? walletId,
    required String targetCurrency,
  }) => _spending(
    start: start,
    end: end,
    walletId: walletId,
    targetCurrency: targetCurrency,
  );
}
