import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:injectable/injectable.dart';
import 'package:multiple_result/multiple_result.dart';

import '../../../../core/constant/currency_constants.dart';
import '../../../../core/domain/entities/category_entity.dart';
import '../../../../core/domain/entities/wallet_entity.dart';
import '../../../../core/exchange_rates/currency_conversion_service.dart';
import '../../../category/domain/repositories/category_repository.dart';
import '../../../wallet/domain/repositories/wallet_repository.dart';
import '../../../wallet/domain/usecases/get_wallet_book_balance_usecase.dart';
import '../entities/assistant_catalog.dart';
import '../entities/assistant_operation.dart';
import 'assistant_asset_catalog.dart';

@injectable
class LoadAssistantCatalogUseCase {
  const LoadAssistantCatalogUseCase(
    this._wallets,
    this._categories,
    this._balance,
    this._conversion,
    this._assets,
  );

  final AssistantAssetCatalog _assets;
  final GetWalletBookBalanceUseCase _balance;
  final CurrencyConversionService _conversion;
  final WalletRepository _wallets;
  final CategoryRepository _categories;

  Future<Result<AssistantCatalog, CcFailure>> call() async {
    final (wallets, categories) = await (
      _wallets.getWallets(),
      _categories.getCategories(),
    ).wait;
    final failure = wallets.tryGetError() ?? categories.tryGetError();
    if (failure != null) return Error(failure);
    final available = wallets
        .tryGetSuccess()!
        .where((wallet) => wallet.type != WalletType.investment)
        .toList();
    final balances = <String, int>{};
    final spendable = <String, int>{};
    final currency = CurrencyConstants.currentPrimaryCurrency;
    await Future.wait(
      available.map((wallet) async {
        final balance = (await _balance(wallet.id)).tryGetSuccess();
        if (balance == null) return;
        balances[wallet.id] = balance;
        final converted = await _conversion.convertAmount(
          amount: balance,
          fromCurrency: wallet.currencyCode,
          toCurrency: currency,
        );
        final value = converted.tryGetSuccess();
        if (value != null) spendable[wallet.id] = value;
      }),
    );
    return Success(
      AssistantCatalog(
        available,
        categories
            .tryGetSuccess()!
            .where(
              (category) =>
                  category.hasEnabled &&
                  const {
                    CategoryType.income,
                    CategoryType.expense,
                    CategoryType.investment,
                    CategoryType.liability,
                  }.contains(category.type),
            )
            .toList(),
        investments: wallets
            .tryGetSuccess()!
            .where(
              (w) =>
                  w.type == WalletType.investment &&
                  _assets.allowedTypes.any(AssistantOperation.isInvestment),
            )
            .toList(),
        liabilities: (await _assets.liabilities()).tryGetSuccess() ?? const [],
        allowedAssetTypes: _assets.allowedTypes,
        balances: balances,
        spendable: spendable,
        balanceCurrency: currency,
      ),
    );
  }
}
