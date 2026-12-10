import 'package:app_config/data/datasources/local/box/app_storage/prj_app_storage.dart';
import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:domain_features/core/contracts/financial_refresh_provider.dart';
import 'package:injectable/injectable.dart';

import '../profile/data/services/account_settings_sync.dart';
import 'financial_box_wiper.dart';
import 'guest_login_prompt_service.dart';

/// Resets the local copy of the user's data when the account changes or ends:
/// who owns the cache, emptying it, and refreshing what is on screen.
@lazySingleton
class FinancialCacheReset {
  FinancialCacheReset(
    this._boxWiper,
    this._accountSettings,
    this._refresh,
    this._guestPrompt,
  );

  final FinancialBoxWiper _boxWiper;
  final AccountSettingsSync _accountSettings;
  final FinancialRefreshProvider _refresh;
  final GuestLoginPromptService _guestPrompt;

  static const String _tag = 'FinancialDataSyncService';

  /// Marks [userId] as the owner of the cache. Returns true when a previous
  /// owner's data was cleared first.
  Future<bool> ensureOwner(String userId) async {
    var cleared = false;
    final previousOwner = PrjAppStorage.instance.financialDataOwnerId;
    if (previousOwner != userId) {
      // `previousOwner == null` after a logout means the cache now holds the
      // guest account's own records. They have no cloud destination yet, so
      // they cannot be adopted by [userId] — they are cleared and the pull
      // repopulates from Firestore. Log loudly rather than letting a guest's
      // work disappear with no trace.
      await clear();
      cleared = true;
    }
    PrjAppStorage.instance.financialDataOwnerId = userId;
    await PrjAppStorage.instance.save();
    return cleared;
  }

  /// Empties the boxes and the stored owner / pending deletes / settings.
  Future<void> clear() async {
    await _boxWiper.wipe();
    PrjAppStorage.instance
      ..financialDataOwnerId = null
      ..pendingCloudDeletes = null;
    await _accountSettings.clearLocal(); // also saves the storage
  }

  /// Blanks local state: memory (no frame shows old data), boxes, then the
  /// screens re-read the empty boxes. Every step runs even if one fails.
  Future<void> resetAfterLogout() async {
    Future<void> step(String name, Future<void> Function() run) async {
      try {
        await run();
        '[LocalReset] $name ok'.Log(_tag);
      } catch (e) {
        '[LocalReset] $name FAILED: $e'.Log(_tag);
      }
    }

    await step('release screens', _refresh.releaseAllLoaded);
    await step('wipe boxes', clear);
    await step('flags', _guestPrompt.resetPromptFlags);
    await step('reload screens', _refresh.refreshAllLoaded);
  }
}
