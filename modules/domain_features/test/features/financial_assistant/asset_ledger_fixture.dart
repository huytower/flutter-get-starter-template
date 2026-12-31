import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/constant/currency_constants.dart';
import 'package:domain_features/core/contracts/user_level_provider.dart';
import 'package:domain_features/core/domain/entities/category_entity.dart';
import 'package:domain_features/core/domain/entities/liability_entity.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:domain_features/core/domain/entities/user_level_status_entity.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/core/exchange_rates/conversion_use.dart';
import 'package:domain_features/core/exchange_rates/currency_conversion_service.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_catalog.dart';
import 'package:domain_features/features/financial_assistant/domain/usecases/assistant_asset_catalog.dart';
import 'package:domain_features/features/financial_assistant/domain/usecases/assistant_asset_ledger.dart';
import 'package:domain_features/features/financial_assistant/domain/usecases/assistant_ledger.dart';
import 'package:domain_features/features/financial_assistant/domain/usecases/assistant_transfer_ledger.dart';
import 'package:domain_features/features/liability/domain/entities/liability_balance_entity.dart';
import 'package:domain_features/features/liability/domain/repositories/liability_repository.dart';
import 'package:domain_features/features/liability/domain/usecases/get_liability_balances_usecase.dart';
import 'package:domain_features/features/liability/domain/usecases/record_liability_payment_usecase.dart';
import 'package:domain_features/features/transaction/domain/repositories/transaction_repository.dart';
import 'package:domain_features/features/transaction/domain/usecases/create_investment_transaction_usecase.dart';
import 'package:domain_features/features/transaction/domain/usecases/create_transaction_usecase.dart';
import 'package:domain_features/features/transaction/domain/usecases/create_wallet_transfer_usecase.dart';
import 'package:domain_features/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:domain_features/features/wallet/domain/usecases/get_wallet_book_balance_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';

final assetDate = DateTime(
  DateTime.now().year,
  DateTime.now().month,
  DateTime.now().day,
);
final bookCurrency = CurrencyConstants.currentPrimaryCurrency;

class AssetLedgerFixture {
  AssetLedgerFixture({String? liquidCurrency, String? investmentCurrency}) {
    liquid = WalletEntity(
      id: 'cash',
      name: 'Cash',
      balance: 1000,
      iconCode: 0,
      type: WalletType.cash,
      createdAt: assetDate,
      updatedAt: assetDate,
      currencyCode: liquidCurrency ?? bookCurrency,
    );
    position = WalletEntity(
      id: 'fund',
      name: 'Quỹ A',
      balance: 0,
      iconCode: 0,
      type: WalletType.investment,
      categoryId: 'invest',
      createdAt: assetDate,
      updatedAt: assetDate,
      currencyCode: investmentCurrency ?? bookCurrency,
    );
    wallets.items.addAll({liquid.id: liquid, position.id: position});
    liabilities.items.addAll({
      'borrow': debt('borrow', LiabilityDirection.borrow),
      'lend': debt('lend', LiabilityDirection.lend),
    });
    balances.items = [
      for (final item in liabilities.items.values)
        LiabilityBalanceEntity(liability: item, outstandingBalance: 1000),
    ];
    investment = CreateInvestmentTransactionUseCase(
      transactions,
      wallets,
      walletBalance,
      conversion,
    );
    payment = RecordLiabilityPaymentUseCase(
      liabilities,
      transactions,
      wallets,
      walletBalance,
      conversion,
    );
    availability = AssistantAssetCatalog(levels, balances);
    assets = AssistantAssetLedger(
      investment,
      payment,
      transactions,
      availability,
      conversion,
    );
    transfers = AssistantTransferLedger(
      CreateWalletTransferUseCase(
        transactions,
        wallets,
        walletBalance,
        conversion,
      ),
      transactions,
      conversion,
    );
    ledger = AssistantLedger(
      transactions,
      _Create(),
      conversion,
      assets,
      transfers,
    );
  }
  final levels = AssetLevels();
  late final AssistantAssetCatalog availability;
  final transactions = AssetTransactions();
  final wallets = AssetWallets();
  final liabilities = AssetLiabilities();
  final balances = AssetBalances();
  final walletBalance = AssetWalletBalance();
  final conversion = AssetConversion();
  late final WalletEntity liquid;
  late final WalletEntity position;
  late final CreateInvestmentTransactionUseCase investment;
  late final RecordLiabilityPaymentUseCase payment;
  late final AssistantAssetLedger assets;
  late final AssistantLedger ledger;
  late final AssistantTransferLedger transfers;

  AssistantCatalog get catalog => AssistantCatalog(
    [liquid],
    [
      const CategoryEntity(
        id: 'invest',
        nameKey: 'test_invest',
        iconCode: 0,
        groupId: 'invest',
        type: CategoryType.investment,
      ),
      const CategoryEntity(
        id: 'debt',
        nameKey: 'test_debt',
        iconCode: 0,
        groupId: 'debt',
        type: CategoryType.liability,
      ),
    ],
    investments: [position],
    liabilities: balances.items,
    allowedAssetTypes: availability.allowedTypes,
    spendable: {'cash': walletBalance.available},
    balances: {'cash': walletBalance.available},
    balanceCurrency: bookCurrency,
  );

  LiabilityEntity debt(String id, String direction) => LiabilityEntity(
    id: id,
    direction: direction,
    principalAmount: 1000,
    categoryId: 'debt',
    categoryLabel: id == 'borrow' ? 'Khoản vay A' : 'Khoản cho vay B',
    categoryIconCode: 0,
    walletId: 'cash',
    repaymentMethod: LiabilityRepaymentMethod.lumpSum,
    createdAt: assetDate,
    updatedAt: assetDate,
    currencyCode: bookCurrency,
  );
}

class AssetTransactions extends Fake implements TransactionRepository {
  final items = <String, TransactionEntity>{};
  @override
  Future<Result<void, CcFailure>> saveTransactions(
    List<TransactionEntity> transactions, {
    bool Function()? canWrite,
  }) async {
    final previous = Map<String, TransactionEntity>.of(items);
    for (final transaction in transactions) {
      if (canWrite?.call() == false) {
        items
          ..clear()
          ..addAll(previous);
        return const Error(CcValidationFailure('cancelled'));
      }
      final result = await createTransaction(transaction);
      if (result.isError()) {
        items
          ..clear()
          ..addAll(previous);
        return result;
      }
    }
    return const Success(null);
  }

  int writes = 0;
  int hiddenReads = 0;
  bool failMirror = false;
  void Function(TransactionEntity)? onCreate;
  @override
  Future<Result<TransactionEntity?, CcFailure>> getTransactionById(
    String id,
  ) async {
    if (hiddenReads > 0) {
      hiddenReads--;
      return const Success(null);
    }
    return Success(items[id]);
  }

  @override
  Future<Result<void, CcFailure>> createTransaction(
    TransactionEntity transaction,
  ) async {
    writes++;
    if (failMirror && transaction.type == TransactionType.investmentIn) {
      return const Error(CcServerFailure('mirror write failed'));
    }
    items[transaction.id] = transaction;
    onCreate?.call(transaction);
    return const Success(null);
  }

  @override
  Future<Result<void, CcFailure>> deleteTransaction(String id) async {
    items.remove(id);
    return const Success(null);
  }

  @override
  Future<Result<List<TransactionEntity>, CcFailure>> getTransactionsByPeriod(
    DateTime start,
    DateTime end,
  ) async => Success(
    items.values
        .where((t) => !t.date.isBefore(start) && !t.date.isAfter(end))
        .toList(),
  );
  @override
  Future<Result<List<TransactionEntity>, CcFailure>>
  getListTransactions() async => Success(items.values.toList());
}

class AssetWallets extends Fake implements WalletRepository {
  final items = <String, WalletEntity>{};
  @override
  Future<Result<WalletEntity, CcFailure>> getWallet(String id) async =>
      Success(items[id]!);
  @override
  Future<Result<void, CcFailure>> updateWallet(WalletEntity wallet) async {
    items[wallet.id] = wallet;
    return const Success(null);
  }
}

class AssetWalletBalance extends Fake implements GetWalletBookBalanceUseCase {
  int available = 1000;
  void Function()? onRead;
  @override
  Future<Result<int, CcFailure>> call(String walletId) async {
    onRead?.call();
    return Success(available);
  }
}

class AssetLiabilities extends Fake implements LiabilityRepository {
  final items = <String, LiabilityEntity>{};
  @override
  Future<Result<LiabilityEntity?, CcFailure>> findLiability(String id) async =>
      Success(items[id]);
  @override
  Future<Result<void, CcFailure>> updateLiability(
    LiabilityEntity liability,
  ) async {
    items[liability.id] = liability;
    return const Success(null);
  }
}

class AssetBalances extends Fake implements GetLiabilityBalancesUseCase {
  List<LiabilityBalanceEntity> items = [];
  @override
  Future<Result<List<LiabilityBalanceEntity>, CcFailure>> call() async =>
      Success(items);
}

class AssetConversion extends Fake implements CurrencyConversionService {
  bool hasFailure = false;
  final rates = <String, int>{};
  @override
  Future<Result<int, CcFailure>> convertAmount({
    required num amount,
    required String fromCurrency,
    required String toCurrency,
    DateTime? date,
    ConversionUse use = ConversionUse.display,
  }) async => hasFailure
      ? const Error(CcServerFailure('FX unavailable'))
      : Success((amount * (rates['$fromCurrency/$toCurrency'] ?? 1)).round());
}

class _Create extends Fake implements CreateTransactionUseCase {}

class AssetLevels extends Fake implements UserLevelProvider {
  int level = 3;
  bool hasVip = false;
  @override
  UserLevelStatusEntity get status => UserLevelStatusEntity(
    level: level,
    hasVip: hasVip,
    reconciliationStreak: 0,
    hasMinBudgets: false,
    hasPositiveCashFlow: false,
    fixedBudgetCount: 0,
    completedGuidelineCount: 0,
  );
}
