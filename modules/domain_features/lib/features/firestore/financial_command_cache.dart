import 'dart:convert';

import 'package:app_config/data/datasources/local/box/app_storage/prj_app_storage.dart';
import 'package:injectable/injectable.dart';

import 'financial_command_outbox.dart';

/// Account-scoped persistence in the existing encrypted application box.
@lazySingleton
class FinancialCommandCache {
  FinancialCommandOutbox open(String ownerId) {
    final storage = PrjAppStorage.instance;
    if (storage.financialDataOwnerId != ownerId) {
      throw StateError('Financial cache owner mismatch');
    }
    return FinancialCommandOutbox(
      encoded: storage.financialCommandsJson,
      ownerId: ownerId,
      persist: (encoded) async {
        if (storage.financialDataOwnerId != ownerId) {
          throw StateError('Financial cache owner changed');
        }
        final previous = storage.financialCommandsJson;
        storage.financialCommandsJson = encoded;
        try {
          await storage.save();
        } catch (_) {
          storage.financialCommandsJson = previous;
          rethrow;
        }
      },
    );
  }

  Map<String, dynamic>? confirmed(String ownerId) {
    final storage = PrjAppStorage.instance;
    if (storage.financialDataOwnerId != ownerId) {
      throw StateError('Financial cache owner mismatch');
    }
    final encoded = storage.confirmedFinancialLedgerJson;
    return encoded == null
        ? null
        : Map<String, dynamic>.from(jsonDecode(encoded) as Map);
  }

  Future<void> saveConfirmed(
    String ownerId,
    Map<String, dynamic> snapshot,
  ) async {
    final storage = PrjAppStorage.instance;
    if (storage.financialDataOwnerId != ownerId) {
      throw StateError('Financial cache owner changed');
    }
    storage.confirmedFinancialLedgerJson = jsonEncode(snapshot);
    final state = Map<String, dynamic>.from(snapshot['state'] as Map);
    storage.hasEverReconciled = state['hasEverReconciled'] as bool;
    await storage.save();
  }
}
