import 'dart:async';
import 'dart:io';

import 'package:app_config/data/datasources/local/box/app_storage/prj_app_storage.dart';
import 'package:app_config/data/datasources/local/box/prj_hive_box.dart';
import 'package:app_config/data/datasources/local/box/prj_hive_opener.dart';
import 'package:cc_bridge/export_cc_bridge.dart';
import 'package:domain_features/core/contracts/financial_refresh_provider.dart';
import 'package:domain_features/core/data/sync/firestore_sync_service.dart';
import 'package:domain_features/features/profile/data/datasources/account_settings_sync_datasource.dart';
import 'package:domain_features/features/profile/data/services/account_settings_sync.dart';
import 'package:domain_features/features/transaction/data/models/transaction_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

void main() {
  late Directory directory;
  late Box<TransactionModel> transactions;
  late _Session session;

  setUpAll(() async {
    PrjHiveOpener.configure(List<int>.filled(32, 7));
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

  test('regression: delayed A fetch cannot send settings to B', () async {
    final cloud = _Delayed();
    final sync = AccountSettingsSync(
      AccountSettingsSyncDataSource(cloud, session),
      session,
      _Refresh(),
    );
    PrjAppStorage.instance.birthYear = 1991;
    final ongoing = sync.adoptAccount();
    await cloud.started.future;
    session.signIn('B');
    cloud.response.complete([]);
    await ongoing;
    expect(cloud.written, isEmpty);
  });
  test(
    'regression: later local edit stays pending in the same session',
    () async {
      final cloud = _Delayed();
      final sync = AccountSettingsSync(
        AccountSettingsSyncDataSource(cloud, session),
        session,
        _Refresh(),
      );
      PrjAppStorage.instance.birthYear = 1992;
      final ongoing = sync.adoptAccount();
      await cloud.started.future;
      PrjAppStorage.instance.birthYear = 1993;
      await PrjAppStorage.instance.save();
      cloud.response.complete([]);
      await ongoing;
      expect(PrjAppStorage.instance.birthYear, 1993);
      expect(sync.pendingCount, 1);
    },
  );
}

class _Delayed implements FirestoreSyncService {
  final started = Completer<void>();
  final response = Completer<List<Map<String, dynamic>>>();
  List<Object?> written = [];
  @override
  Future<List<Map<String, dynamic>>> fetchFromFirestore({
    required String userId,
    required String collectionName,
  }) async {
    started.complete();
    return response.future;
  }

  @override
  Future<String?> syncToFirestore<T>({
    required String userId,
    required String collectionName,
    required String localId,
    required Map<String, dynamic> data,
    String? remoteId,
    DateTime? lastSyncedAt,
  }) async {
    written = [userId, collectionName, localId, data['birthYear']];
    return localId;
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
