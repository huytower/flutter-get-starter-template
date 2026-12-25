import 'package:app_config/data/datasources/local/box/app_storage/prj_app_storage.dart';
import 'package:domain_features/features/budget_limit/data/models/budget_limit_model.dart';
import 'package:domain_features/features/category/data/models/category_model.dart';
import 'package:domain_features/features/liability/data/models/liability_installment_model.dart';
import 'package:domain_features/features/liability/data/models/liability_model.dart';
import 'package:domain_features/features/reconciliation/data/models/reconciliation_allocation_model.dart';
import 'package:domain_features/features/reconciliation/data/models/reconciliation_model.dart';
import 'package:domain_features/features/transaction/data/models/transaction_model.dart';
import 'package:domain_features/features/wallet/data/models/wallet_hive_model.dart';

Map<String, Map<String, Object>> storageQaRecords(String owner) {
  final date = DateTime.utc(2026, 12, 20);
  return {
    'application': {
      'key_default': PrjAppStorage(
        financialDataOwnerId: owner,
        currencyCode: 'VND',
        pendingCloudDeletes: ['transactions/removed'],
        accountSettingsSyncedJson: '{"currencyCode":"VND"}',
        completedGuidelineTaskIds: ['first_expense'],
      ),
    },
    'wallet': {
      for (final item in [
        ('bank', 10000000),
        ('investment-cash', 1000),
        ('audit-cash', 100),
      ])
        item.$1: WalletHiveModel(
          id: item.$1,
          name: item.$1,
          balance: item.$2,
          iconCode: 1,
          type: 'cash',
          createdAt: date,
          currencyCode: 'VND',
        ),
      'position': WalletHiveModel(
        id: 'position',
        name: 'Position',
        balance: 0,
        iconCode: 1,
        type: 'investment',
        createdAt: date,
        currencyCode: 'VND',
      ),
      'cash': WalletHiveModel(
        id: 'cash',
        name: 'Cash',
        balance: 5000000,
        iconCode: 1,
        type: 'cash',
        createdAt: date,
        currencyCode: 'VND',
        syncStatus: 'pending',
        remoteId: 'remote-cash',
        lastModifiedAt: date,
        lastSyncedAt: date,
      ),
    },
    'category': {
      'food': CategoryModel(
        id: 'food',
        nameKey: 'food',
        iconCode: 1,
        groupId: 'living',
        hasEnabled: false,
        syncStatus: 'pending',
        lastModifiedAt: date,
      ),
    },
    'transaction': {
      for (final item in [
        ('income', 'income', 'bank', 2000000),
        ('expense', 'expense', 'cash', 150000),
        ('transfer-out', 'transferOut', 'bank', 500000),
        ('transfer-in', 'transferIn', 'cash', 500000),
      ])
        item.$1: TransactionModel(
          id: item.$1,
          type: item.$2,
          walletId: item.$3,
          amount: item.$4,
          categoryId: 'food',
          date: date.toIso8601String(),
          currencyCode: 'VND',
          syncStatus: 'pending',
          transferId: item.$2.startsWith('transfer') ? 'sample-transfer' : null,
        ),
      'adjustment': TransactionModel(
        id: 'adjustment',
        type: 'expense',
        amount: 10,
        walletId: 'audit-cash',
        categoryId: 'food',
        date: date.toIso8601String(),
        currencyCode: 'VND',
        syncStatus: 'pending',
      ),
      for (final leg in ['out', 'in'])
        leg: TransactionModel(
          id: leg,
          type: leg == 'out' ? 'investmentOut' : 'investmentIn',
          amount: 250,
          walletId: leg == 'out' ? 'investment-cash' : 'position',
          investmentWalletId: 'position',
          transferId: 'pair',
          date: date.toIso8601String(),
          currencyCode: 'VND',
          syncStatus: 'pending',
          lastModifiedAt: date,
          categoryId: 'food',
          note: 'fixture',
          lat: 10,
          lng: 20,
        ),
      'deleted': TransactionModel(
        id: 'deleted',
        type: 'expense',
        amount: 25,
        walletId: 'cash',
        deletedAt: date.toIso8601String(),
        syncStatus: 'pending',
      ),
    },
    'budget': {
      'food': BudgetLimitModel(
        id: 'food',
        categoryId: 'food',
        name: 'Food',
        limit: 500,
        order: 2,
        hasClosed: false,
        hasFixedPrice: true,
        currencyCode: 'VND',
        syncStatus: 'pending',
        lastModifiedAt: date,
      ),
    },
    'reconciliation': {
      'audit': ReconciliationModel(
        id: 'audit',
        year: 2026,
        week: 51,
        systemTotal: 100,
        actualTotal: 90,
        difference: -10,
        date: date.toIso8601String(),
        adjustmentTransactionIds: ['adjustment'],
        allocations: [
          ReconciliationAllocationModel(
            walletId: 'audit-cash',
            walletName: 'Audit cash',
            bookBalance: 100,
            actualBalance: 90,
          ),
        ],
        currencyCode: 'VND',
        syncStatus: 'pending',
      ),
    },
    'loan': {
      'borrow': LiabilityModel(
        id: 'borrow',
        direction: 'borrow',
        principalAmount: 300,
        categoryId: 'food',
        categoryLabel: 'Food',
        walletId: 'cash',
        repaymentMethod: 'installment',
        createdAt: date.toIso8601String(),
        installments: [
          LiabilityInstallmentModel(
            dueDate: date.toIso8601String(),
            amount: 30,
          ),
        ],
        currencyCode: 'VND',
        syncStatus: 'pending',
        lastModifiedAt: date,
      ),
    },
  };
}
