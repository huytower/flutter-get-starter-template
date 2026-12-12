import 'package:domain_features/core/di/di.dart';
import 'package:domain_features/core/domain/entities/category_entity.dart';
import 'package:domain_features/core/domain/entities/liability_direction.dart';
import 'package:domain_features/core/domain/entities/liability_repayment_method.dart';
import 'package:domain_features/core/domain/entities/transaction_type.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/features/budget_limit/domain/entities/budget_limit_entity.dart';
import 'package:domain_features/features/budget_limit/domain/repositories/budget_limit_repository.dart';
import 'package:domain_features/features/category/domain/repositories/category_repository.dart';
import 'package:domain_features/features/liability/domain/usecases/create_liability_usecase.dart';
import 'package:domain_features/features/transaction/domain/entities/investment_direction.dart';
import 'package:domain_features/features/transaction/domain/usecases/create_investment_transaction_usecase.dart';
import 'package:domain_features/features/transaction/domain/usecases/create_transaction_usecase.dart';
import 'package:domain_features/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:domain_features/features/wallet/domain/usecases/get_wallet_balances_usecase.dart';

/// The sample money the store shots show, in US dollars: three spending
/// wallets, two stocks, a car loan and a credit card, this month's budgets and
/// a few days of spending. Written through the app's own use cases, so every
/// balance is the one the app itself computes.
Future<void> seedStoreShotData() async {
  final now = DateTime.now();
  DateTime day(int daysAgo, [int hour = 12]) =>
      DateTime(now.year, now.month, now.day - daysAgo, hour);
  final start = day(40);

  final categories = {
    for (final c
        in (await getIt<CategoryRepository>().getCategories()).tryGetSuccess()!)
      c.id: c,
  };

  final wallets = getIt<WalletRepository>();
  WalletEntity wallet(
    String id,
    String type,
    String name,
    int balance,
    int order,
  ) => WalletEntity(
    id: id,
    name: name,
    balance: balance,
    iconCode: 0,
    type: type,
    createdAt: start,
    updatedAt: start,
    displayOrder: order,
  );
  // The app creates Cash and Bank itself on first read; fill them in.
  final defaults = (await wallets.getWallets()).tryGetSuccess()!;
  for (final w in defaults) {
    // ignore: avoid_print
    print('DEFAULT ${w.id} ${w.type}');
    final r = await wallets.updateWallet(
      w.copyWith(balance: w.type == WalletType.cash ? 1420 : 6230),
    );
    // ignore: avoid_print
    print('UPDATE ${r.isSuccess()} ${r.tryGetError()}');
  }
  await wallets.addWallet(
    wallet('fund', WalletType.emergencyFund, 'Emergency fund', 5240, 2),
  );

  final investments = getIt<CreateInvestmentTransactionUseCase>();
  final stock = categories['inv1']!;
  for (final (name, amount) in [('AAPL', 2600), ('NVDA', 2220)]) {
    await investments(
      CreateInvestmentTransactionParams(
        direction: InvestmentDirection.contribute,
        liquidWalletId: 'wallet_bank',
        newItemName: name,
        categoryId: stock.id,
        categoryLabel: stock.nameKey,
        categoryIconCode: stock.iconCode,
        amount: amount,
        date: day(30),
      ),
    );
  }

  final liabilities = getIt<CreateLiabilityUseCase>();
  for (final (id, label, amount) in [
    ('d5', 'Car loan', 4430),
    ('d4', 'Chase Visa 5678', 2400),
  ]) {
    final category = categories[id]!;
    await liabilities(
      CreateLiabilityParams(
        direction: LiabilityDirection.borrow,
        principalAmount: amount,
        categoryId: category.id,
        categoryLabel: label,
        categoryIconCode: category.iconCode,
        walletId: 'wallet_bank',
        repaymentMethod: LiabilityRepaymentMethod.lumpSum,
        finalDueDate: day(-180),
        date: id == 'd4' ? day(8, 9) : day(25),
      ),
    );
  }

  final budgets = getIt<BudgetLimitRepository>();
  var order = 0;
  for (final (id, limit) in [
    ('c1', 400),
    ('c6', 120),
    ('c5', 150),
    ('c47', 600),
  ]) {
    await budgets.createBudget(
      BudgetLimitEntity(
        id: 'b_$id',
        categoryId: id,
        name: '',
        limit: limit,
        order: order++,
      ),
    );
  }

  // ignore: avoid_print
  print(
    'WALLETS ${(await wallets.getWallets()).tryGetSuccess()!.map((w) => "${w.id}=${w.balance}").join(", ")}',
  );
  final create = getIt<CreateTransactionUseCase>();
  Future<void> spend(
    String type,
    String categoryId,
    int amount,
    DateTime date, {
    String wallet = 'wallet_bank',
    String? note,
  }) async {
    final CategoryEntity category = categories[categoryId]!;
    await create(
      CreateTransactionParams(
        type: type,
        amount: amount,
        categoryId: category.id,
        categoryLabel: category.nameKey,
        categoryIconCode: category.iconCode,
        budgetId: type == TransactionType.expense ? 'b_$categoryId' : null,
        walletId: wallet,
        note: note,
        date: date,
      ),
    );
  }

  await spend(TransactionType.income, 'i1', 3200, day(9, 9));
  await spend(
    TransactionType.expense,
    'c1',
    48,
    day(9, 13),
    wallet: 'wallet_cash',
  );
  await spend(TransactionType.expense, 'c6', 32, day(9, 18));
  await spend(TransactionType.expense, 'c47', 86, day(7, 17));
  await spend(
    TransactionType.expense,
    'c1',
    112,
    day(5, 20),
    wallet: 'wallet_cash',
  );
  await spend(TransactionType.expense, 'c5', 18, day(4, 8));
  await spend(
    TransactionType.expense,
    'c1',
    6,
    day(1, 8),
    wallet: 'wallet_cash',
  );
  await spend(TransactionType.expense, 'c47', 64, day(1, 18));
  await spend(
    TransactionType.expense,
    'c1',
    14,
    day(0, 9),
    wallet: 'wallet_cash',
  );
  final b = await getIt<GetWalletBalancesUseCase>()();
  // ignore: avoid_print
  print(
    'BALANCES ${b.tryGetSuccess()?.map((x) => "${x.wallet.id}=${x.bookBalance}").join(", ")} ${b.tryGetError()}',
  );
}
