import 'dart:async';
import 'dart:io';

import 'package:app_config/data/datasources/local/box/app_storage/prj_app_storage.dart';
import 'package:app_config/data/datasources/local/box/prj_hive_box.dart';
import 'package:cc_bridge/export_cc_bridge.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:domain_features/core/contracts/financial_refresh_provider.dart';
import 'package:domain_features/core/data/sync/firestore_sync_service.dart';
import 'package:domain_features/features/budget_limit/data/datasources/budget_limit_sync_datasource.dart';
import 'package:domain_features/features/category/data/datasources/category_sync_datasource.dart';
import 'package:domain_features/features/firestore/financial_data_sync_service.dart';
import 'package:domain_features/features/liability/data/datasources/liability_sync_datasource.dart';
import 'package:domain_features/features/profile/data/services/account_settings_sync.dart';
import 'package:domain_features/features/reconciliation/data/datasources/reconciliation_sync_datasource.dart';
import 'package:domain_features/features/transaction/data/datasources/transaction_sync_datasource.dart';
import 'package:domain_features/features/transaction/data/models/transaction_model.dart';
import 'package:domain_features/features/wallet/data/datasources/wallet_sync_datasource.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

void main() {
  late Directory directory;
  late Box<TransactionModel> transactions;
  late _Session session;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('financial_sync');
    Hive.init(directory.path);
    await PrjAppStorage.register();
    Hive.registerAdapter(TransactionModelAdapter());
    transactions = await Hive.openBox<TransactionModel>(
      PrjHiveBox.TRANSACTION_BOX_NAME,
    );
  });

  setUp(() async {
    await transactions.clear();
    session = _Session();
  });

  tearDown(() => session.changes.close());

  tearDownAll(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  test(
    'a delayed pull cannot merge transactions after a session change',
    () async {
      final cloud = _Cloud();
      final unused = _Unused();
      final refresh = _Refresh();
      final service = FinancialDataSyncService(
        cloud,
        session,
        _Online(),
        unused,
        unused,
        unused,
        unused,
        unused,
        unused,
        refresh,
        unused,
      );

      final oldPull = service.pullFromFirestore();
      await cloud.oldPullStarted.future;
      await session.clearSession();
      session.signIn('B');
      await service.pullFromFirestore();
      cloud.oldResponse.complete([
        {'localId': 'transaction-A', 'amount': 100},
      ]);
      await oldPull;

      expect(transactions.keys, ['transaction-B']);
      expect(transactions.get('transaction-B')?.amount, 200);
      expect(refresh.calls, 1);
    },
  );
  test(
    'a late offline upload adopts the newer cloud edit under the same ID',
    () async {
      final cloudEdit = DateTime.utc(2026, 12, 12, 2, 10);
      final offlineEdit = cloudEdit.subtract(const Duration(minutes: 5));
      final firestore = _VersionedFirestore({
        'localId': 'entry',
        'amount': 70000,
        'lastModifiedAt': cloudEdit.toIso8601String(),
      });
      final cloud = FirestoreSyncService.withFirestore(firestore);
      final unused = _Unused();
      final refresh = _Refresh();
      final service = FinancialDataSyncService(
        cloud,
        session,
        _Online(),
        unused,
        TransactionSyncDataSource(cloud, session),
        unused,
        unused,
        unused,
        unused,
        refresh,
        unused,
      );

      await transactions.put(
        'entry',
        TransactionModel(
          id: 'entry',
          amount: 60000,
          lastModifiedAt: offlineEdit,
        ),
      );
      await service.syncAll();

      expect(firestore.document['amount'], 70000);
      expect(transactions.keys, ['entry']);
      expect(transactions.get('entry')?.amount, 70000);
      expect(transactions.get('entry')?.lastModifiedAt, cloudEdit);
      expect(transactions.get('entry')?.syncStatus, 'synced');
      expect(service.pendingCount.value, 0);
      expect(refresh.calls, 1);

      final laterEdit = cloudEdit.add(const Duration(minutes: 5));
      await transactions.put(
        'entry',
        TransactionModel(id: 'entry', amount: 80000, lastModifiedAt: laterEdit),
      );
      await service.syncAll();

      expect(firestore.document['amount'], 80000);
      expect(firestore.document['lastModifiedAt'], laterEdit.toIso8601String());
      expect(transactions.get('entry')?.amount, 80000);
      expect(transactions.get('entry')?.syncStatus, 'synced');
    },
  );
}

class _Cloud implements FirestoreSyncService {
  final oldPullStarted = Completer<void>();
  final oldResponse = Completer<List<Map<String, dynamic>>>();

  @override
  Future<List<Map<String, dynamic>>> fetchFromFirestore({
    required String userId,
    required String collectionName,
  }) async {
    if (collectionName != 'transactions') return [];
    if (userId == 'A') {
      oldPullStarted.complete();
      return oldResponse.future;
    }
    return [
      {'localId': 'transaction-B', 'amount': 200},
    ];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Session implements SessionContract {
  final changes = StreamController<CcUserEntity?>.broadcast(sync: true);

  @override
  CcUserEntity? currentUser = _User('A');

  @override
  Stream<CcUserEntity?> get userStream => changes.stream;

  void signIn(String id) {
    currentUser = _User(id);
    changes.add(currentUser);
  }

  @override
  Future<void> clearSession() async {
    currentUser = null;
    changes.add(null);
  }

  @override
  bool get hasAuthenticated => currentUser != null;

  @override
  bool get hasAnonymous => false;
}

class _User implements CcUserEntity {
  _User(this.id);

  @override
  final String id;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Online implements InternetConnection {
  @override
  Future<bool> get hasInternetAccess async => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Refresh implements FinancialRefreshProvider {
  int calls = 0;

  @override
  Future<void> refreshAllLoaded() async => calls++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Unused
    implements
        WalletSyncDataSource,
        TransactionSyncDataSource,
        BudgetLimitSyncDataSource,
        ReconciliationSyncDataSource,
        CategorySyncDataSource,
        LiabilitySyncDatasource,
        AccountSettingsSync {
  @override
  int get pendingCount => 0;

  @override
  Future<void> push() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _VersionedFirestore implements FirebaseFirestore {
  _VersionedFirestore(this.document);

  Map<String, dynamic> document;

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) {
    expect(collectionPath, 'users/A/transactions');
    return _Collection();
  }

  @override
  Future<T> runTransaction<T>(
    TransactionHandler<T> transactionHandler, {
    Duration timeout = const Duration(seconds: 30),
    int maxAttempts = 5,
  }) async {
    final transaction = _CloudTransaction(document);
    final result = await transactionHandler(transaction);
    document = transaction.document;
    return result;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ignore: subtype_of_sealed_class, Firestore test double.
class _Collection implements CollectionReference<Map<String, dynamic>> {
  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) {
    expect(path, 'entry');
    return _Document();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ignore: subtype_of_sealed_class, Firestore test double.
class _Document implements DocumentReference<Map<String, dynamic>> {
  @override
  String get id => 'entry';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ignore: subtype_of_sealed_class, Firestore test double.
class _Snapshot<T> implements DocumentSnapshot<T> {
  _Snapshot(this.value);

  final T value;

  @override
  T data() => value;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CloudTransaction implements Transaction {
  _CloudTransaction(this.document);

  Map<String, dynamic> document;

  @override
  Future<DocumentSnapshot<T>> get<T extends Object?>(
    DocumentReference<T> documentReference,
  ) async => _Snapshot(document as T);

  @override
  Transaction set<T>(
    DocumentReference<T> reference,
    T data, [
    SetOptions? options,
  ]) {
    document = {...document, ...data as Map<String, dynamic>};
    return this;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
