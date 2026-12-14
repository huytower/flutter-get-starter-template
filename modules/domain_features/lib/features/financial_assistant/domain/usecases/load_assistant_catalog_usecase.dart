import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:injectable/injectable.dart';
import 'package:multiple_result/multiple_result.dart';

import '../../../../core/domain/entities/category_entity.dart';
import '../../../../core/domain/entities/wallet_entity.dart';
import '../../../category/domain/repositories/category_repository.dart';
import '../../../wallet/domain/repositories/wallet_repository.dart';
import '../entities/assistant_catalog.dart';

@injectable
class LoadAssistantCatalogUseCase {
  const LoadAssistantCatalogUseCase(this._wallets, this._categories);

  final WalletRepository _wallets;
  final CategoryRepository _categories;

  Future<Result<AssistantCatalog, CcFailure>> call() async {
    final (wallets, categories) = await (
      _wallets.getWallets(),
      _categories.getCategories(),
    ).wait;
    final failure = wallets.tryGetError() ?? categories.tryGetError();
    if (failure != null) return Error(failure);
    return Success(
      AssistantCatalog(
        wallets
            .tryGetSuccess()!
            .where((wallet) => wallet.type != WalletType.investment)
            .toList(),
        categories
            .tryGetSuccess()!
            .where(
              (category) =>
                  category.hasEnabled &&
                  const {
                    CategoryType.income,
                    CategoryType.expense,
                  }.contains(category.type),
            )
            .toList(),
      ),
    );
  }
}
