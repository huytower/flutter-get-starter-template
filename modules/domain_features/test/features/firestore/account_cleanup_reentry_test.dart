import 'dart:async';
import 'dart:io';

import 'package:app_config/data/datasources/local/box/app_storage/prj_app_storage.dart';
import 'package:app_config/data/datasources/local/box/prj_hive_box.dart';
import 'package:app_config/data/datasources/local/box/prj_hive_opener.dart';
import 'package:cc_bridge/export_cc_bridge.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:domain_features/core/contracts/financial_refresh_provider.dart';
import 'package:domain_features/core/data/sync/account_cleanup_diagnostics.dart';
import 'package:domain_features/core/data/sync/account_cleanup_stage.dart';
import 'package:domain_features/core/data/sync/firestore_cache_lifecycle.dart';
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
import 'package:shared_preferences/shared_preferences.dart';

import 'recording_cleanup_reporter.dart';

void main() {
  late Directory directory;
  late Box<TransactionModel> transactions;
  late SharedPreferences preferences;
  late _Session session;
  late RecordingCleanupReporter reporter;
  late AccountCleanupDiagnostics diagnostics;

  setUpAll(() async {
    PrjHiveOpener.configure(List<int>.filled(32, 7));
    directory = await Directory.systemTemp.createTemp('cleanup_reentry');
    Hive.init(directory.path);
    await PrjAppStorage.register();
    Hive.registerAdapter(TransactionModelAdapter());
    transactions = await Hive.openBox<TransactionModel>(
      PrjHiveBox.TRANSACTION_BOX_NAME,
    );
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    await transactions.clear();
    PrjAppStorage.instance
      ..financialDataOwnerId = 'A'
      ..pendingCloudDeletes = ['transactions/old-A'];
    await PrjAppStorage.instance.save();
    await transactions.put(
      'local-A',
      TransactionModel(id: 'local-A', amount: 10),
    );
    session = _Session();
    reporter = RecordingCleanupReporter();
    diagnostics = AccountCleanupDiagnostics(reporter);
  });

  tearDown(() => session.changes.close());
  tearDownAll(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  FinancialDataSyncService serviceFor(
    FirestoreCacheLifecycle cache, {
    bool online = true,
  }) {
    final cloud = FirestoreSyncService(cache, null, null);
    final unused = _LocalCollaborators();
    return FinancialDataSyncService(
      cloud,
      session,
      _Connection(online),
      unused,
      unused,
      unused,
      unused,
      unused,
      unused,
      unused,
      unused,
    );
  }

  test('opening login preserves guest data and leaves cleanup idle', () async {
    session.currentUser = null;
    PrjAppStorage.instance.financialDataOwnerId = null;
    await PrjAppStorage.instance.save();
    final native = _NativeClient();
    final cache = FirestoreCacheLifecycle.withClient(
      preferences,
      () => native,
      diagnostics,
    );
    final service = serviceFor(cache, online: false);
    final stages = <AccountCleanupStage>[];
    cache.stage.addListener(() => stages.add(cache.stage.value));

    await service.prepareForLogin();
    await service.prepareForLogin();

    expect(native.events, isEmpty);
    expect(stages, isEmpty);
    expect(preferences.getKeys(), isEmpty);
    expect(transactions.keys, ['local-A']);

    session.signIn('B');
    await service.syncAuthenticatedData();
    expect(native.events, ['terminate', 'clear']);
    expect(stages, isEmpty);
    expect(transactions, isEmpty);
    expect(PrjAppStorage.instance.financialDataOwnerId, 'B');
  });

  for (final nextUser in ['A', 'B']) {
    for (final online in [true, false]) {
      test(
        'logout A then $nextUser, online=$online, reuses cleanup and wipes guest',
        () async {
          final native = _NativeClient();
          final cache = FirestoreCacheLifecycle.withClient(
            preferences,
            () => native,
            diagnostics,
          );
          final service = serviceFor(cache, online: online);

          expect(await service.logoutSafely(), LogoutResult.success);
          expect(session.currentUser, isNull);
          expect(transactions, isEmpty);
          expect(PrjAppStorage.instance.pendingCloudDeletes, isNull);
          service.startWatching();
          await transactions.put(
            'guest',
            TransactionModel(id: 'guest', amount: 20),
          );
          await service.prepareForLogin().timeout(const Duration(seconds: 2));
          await service.prepareForLogin().timeout(const Duration(seconds: 2));
          session.signIn(nextUser);
          await service.syncAuthenticatedData().timeout(
            const Duration(seconds: 2),
          );

          expect(native.events, ['terminate', 'clear']);
          expect(cache.hasBlocked, isFalse);
          expect(PrjAppStorage.instance.financialDataOwnerId, nextUser);
          expect(transactions.keys, online ? ['cloud-$nextUser'] : isEmpty);
          expect(
            native.reads.every((path) => path.startsWith('users/$nextUser/')),
            isTrue,
          );
          expect(native.reads, online ? isNotEmpty : isEmpty);

          // A real read dirties the clean proof, even for the same UID.
          expect(await service.logoutSafely(), LogoutResult.success);
          expect(
            native.events.where((event) => event == 'clear').length,
            online ? 2 : 1,
          );
        },
      );
    }
  }

  for (final checkpoint in ['terminate', 'clear', 'signOut', 'afterSignOut']) {
    for (final nextUser in ['A', 'B']) {
      test(
        'restart during $checkpoint recovers before login $nextUser offline',
        () async {
          final oldNative = _NativeClient()..pausedAt = checkpoint;
          final oldCache = FirestoreCacheLifecycle.withClient(
            preferences,
            () => oldNative,
            diagnostics,
          );
          final oldService = serviceFor(oldCache, online: false);
          if (checkpoint == 'signOut' || checkpoint == 'afterSignOut') {
            session.pausedAt = checkpoint;
          }
          unawaited(oldService.logoutSafely());
          if (session.pausedAt != null) {
            await session.reachedPause.future;
          } else {
            await oldNative.reachedPause.future;
          }
          expect(oldCache.hasBlocked, isTrue);
          expect(() => oldCache.client, throwsStateError);
          var hasLoginOpened = false;
          unawaited(
            oldService.prepareForLogin().then((_) => hasLoginOpened = true),
          );
          await Future<void>.delayed(Duration.zero);
          expect(hasLoginOpened, isFalse);
          expect(
            oldNative.events.where((event) => event == 'terminate').length,
            1,
          );

          // Recreate RAM-only objects from durable preferences and Hive contents.
          // The old native future never resumes, as with an OS-killed process.
          final persisted = {
            for (final key in preferences.getKeys()) key: preferences.get(key)!,
          };
          SharedPreferences.setMockInitialValues(persisted);
          preferences = await SharedPreferences.getInstance();
          await transactions.close();
          transactions = await Hive.openBox<TransactionModel>(
            PrjHiveBox.TRANSACTION_BOX_NAME,
          );
          final restoredUser = session.currentUser;
          await session.changes.close();
          session = _Session()..currentUser = restoredUser;
          final native = _NativeClient();
          final cache = FirestoreCacheLifecycle.withClient(
            preferences,
            () => native,
            diagnostics,
          );
          final restarted = serviceFor(cache, online: false);
          expect(cache.hasPendingAccountCleanup, isTrue);
          await restarted.recoverAccountCleanup().timeout(
            const Duration(seconds: 2),
          );
          await restarted.prepareForLogin().timeout(const Duration(seconds: 2));
          expect(session.currentUser, isNull);
          expect(transactions, isEmpty);
          expect(cache.hasBlocked, isFalse);
          expect(preferences.getKeys(), isEmpty);
          session.signIn(nextUser);
          await restarted.syncAuthenticatedData().timeout(
            const Duration(seconds: 2),
          );
          expect(PrjAppStorage.instance.financialDataOwnerId, nextUser);
          expect(transactions, isEmpty);
          expect(native.events, ['terminate', 'clear']);
        },
      );
    }
  }

  test(
    'failed native cleanup rejects login, then retry releases the queue',
    () async {
      final native = _NativeClient()..hasClearFailure = true;
      final cache = FirestoreCacheLifecycle.withClient(
        preferences,
        () => native,
        diagnostics,
      );
      final service = serviceFor(cache, online: false);
      expect(await service.logoutSafely(), LogoutResult.cleanupFailed);
      expect(
        reporter.errors.single.reason,
        'account_cleanup.failed.clear_persistence',
      );
      await expectLater(service.prepareForLogin(), throwsStateError);
      expect(session.currentUser?.id, 'A');
      expect(cache.hasBlocked, isTrue);
      expect(native.reads, isEmpty);
      native.hasClearFailure = false;
      await service.retryAccountCleanup().timeout(const Duration(seconds: 2));
      await service.prepareForLogin().timeout(const Duration(seconds: 2));
      session.signIn('B');
      await service.syncAuthenticatedData().timeout(const Duration(seconds: 2));
      expect(cache.hasBlocked, isFalse);
      expect(PrjAppStorage.instance.financialDataOwnerId, 'B');
      expect(transactions, isEmpty);
      expect(native.events, [
        'terminate',
        'clear',
        'terminate',
        'clear',
        'terminate',
        'clear',
      ]);
    },
  );

  test(
    'failed sign-out retries without a second native wipe in the same process',
    () async {
      final native = _NativeClient();
      final cache = FirestoreCacheLifecycle.withClient(
        preferences,
        () => native,
        diagnostics,
      );
      final service = serviceFor(cache, online: false);
      session.hasSignOutFailure = true;
      expect(await service.logoutSafely(), LogoutResult.cleanupFailed);
      expect(cache.hasPendingAccountCleanup, isTrue);
      expect(reporter.errors.single.reason, 'account_cleanup.failed.sign_out');
      expect(() => cache.client, throwsStateError);
      session.hasSignOutFailure = false;
      await service.retryAccountCleanup().timeout(const Duration(seconds: 2));
      await service.prepareForLogin();
      expect(native.events, ['terminate', 'clear']);
      expect(session.currentUser, isNull);
      expect(cache.hasBlocked, isFalse);
    },
  );
}

class _Session implements SessionContract {
  final changes = StreamController<CcUserEntity?>.broadcast(sync: true);
  bool hasSignOutFailure = false;
  String? pausedAt;
  final reachedPause = Completer<void>();
  final _neverCompletes = Completer<void>();
  @override
  CcUserEntity? currentUser = _User('A');
  @override
  Stream<CcUserEntity?> get userStream => changes.stream;
  void signIn(String uid) {
    currentUser = _User(uid);
    changes.add(currentUser);
  }

  @override
  Future<void> clearSession() async {
    if (hasSignOutFailure) throw StateError('Sign-out failed');
    if (pausedAt == 'signOut') {
      reachedPause.complete();
      await _neverCompletes.future;
    }
    currentUser = null;
    changes.add(null);
    if (pausedAt == 'afterSignOut') {
      reachedPause.complete();
      await _neverCompletes.future;
    }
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

class _Connection implements InternetConnection {
  _Connection(this.online);
  final bool online;
  @override
  Future<bool> get hasInternetAccess async => online;
  @override
  Stream<InternetStatus> get onStatusChange => const Stream.empty();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _LocalCollaborators
    implements
        WalletSyncDataSource,
        TransactionSyncDataSource,
        BudgetLimitSyncDataSource,
        ReconciliationSyncDataSource,
        CategorySyncDataSource,
        LiabilitySyncDatasource,
        FinancialRefreshProvider,
        AccountSettingsSync {
  @override
  int get pendingCount => 0;
  @override
  Future<void> clearLocal() => PrjAppStorage.instance.save();
  @override
  Future<void> adoptAccount() async {}
  @override
  Future<void> push() async {}
  @override
  Future<void> releaseAllLoaded() async {}
  @override
  Future<void> refreshAllLoaded() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ignore: subtype_of_sealed_class, Native boundary test double.
class _NativeClient implements FirebaseFirestore {
  final events = <String>[];
  final reads = <String>[];
  String? pausedAt;
  bool hasClearFailure = false;
  final reachedPause = Completer<void>();
  final _neverCompletes = Completer<void>();
  Future<void> _step(String name) async {
    events.add(name);
    if (pausedAt == name) {
      reachedPause.complete();
      await _neverCompletes.future;
    }
  }

  @override
  Future<void> terminate() => _step('terminate');
  @override
  Future<void> clearPersistence() async {
    await _step('clear');
    if (hasClearFailure) throw StateError('Native cache cleanup failed');
  }

  @override
  CollectionReference<Map<String, dynamic>> collection(String path) {
    reads.add(path);
    return _Collection(path);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ignore: subtype_of_sealed_class, Native boundary test double.
class _Collection implements CollectionReference<Map<String, dynamic>> {
  _Collection(this.path);
  @override
  final String path;
  @override
  Future<QuerySnapshot<Map<String, dynamic>>> get([
    GetOptions? options,
  ]) async =>
      _Query(path.endsWith('/transactions') ? path.split('/')[1] : null);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ignore: subtype_of_sealed_class, Native boundary test double.
class _Query implements QuerySnapshot<Map<String, dynamic>> {
  _Query(this.uid);
  final String? uid;
  @override
  List<QueryDocumentSnapshot<Map<String, dynamic>>> get docs =>
      uid == null ? [] : [_Document(uid!)];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ignore: subtype_of_sealed_class, Native boundary test double.
class _Document implements QueryDocumentSnapshot<Map<String, dynamic>> {
  _Document(this.uid);
  final String uid;
  @override
  String get id => 'cloud-$uid';
  @override
  Map<String, dynamic> data() => {'localId': id, 'amount': 30};
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
