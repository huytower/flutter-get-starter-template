import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/ai/ai_quick_entry_config.dart';
import 'package:domain_features/core/ai/ai_quick_entry_config_repository.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:injectable/injectable.dart';
import 'package:multiple_result/multiple_result.dart';

/// [AiQuickEntryConfigRepository] backed by Firebase Remote Config.
///
/// Keys (set in the Firebase console; conditions such as country/region,
/// app version or "user in random percentile" choose who gets which value):
/// - `ai_quick_entry_enabled` (Boolean) — cloud AI on/off: kill switch and
///   staged rollout to new regions.
/// - `ai_quick_entry_daily_limit` (Number) — cloud calls per device per day.
///
/// A key missing in the console keeps the [AiQuickEntryConfig] default.
/// No `setDefaults` here: the App Shell's update policy sets its own defaults,
/// and a second call would replace them.
@LazySingleton(as: AiQuickEntryConfigRepository)
class AiQuickEntryConfigRepositoryImpl implements AiQuickEntryConfigRepository {
  AiQuickEntryConfigRepositoryImpl(this._remoteConfig);

  final FirebaseRemoteConfig _remoteConfig;

  static const enabledKey = 'ai_quick_entry_enabled';
  static const dailyLimitKey = 'ai_quick_entry_daily_limit';
  static const _tag = 'AiQuickEntryConfig';

  /// Fetches once per app session; later calls read the activated values.
  Future<void>? _fetched;

  @override
  Future<Result<AiQuickEntryConfig, CcFailure>> getConfig() async {
    try {
      await (_fetched ??= _fetchAndActivate());
      return Success(_read());
    } catch (e) {
      '[AI_CONFIG] Remote Config unavailable, using defaults: $e'.Log(_tag);
      return Error(CcUnknownFailure(e.toString()));
    }
  }

  Future<void> _fetchAndActivate() async {
    await _remoteConfig.ensureInitialized();
    try {
      await _remoteConfig.fetchAndActivate().timeout(
        const Duration(seconds: 10),
      );
    } catch (e) {
      // Offline / throttled: the values activated on an earlier run apply.
      '[AI_CONFIG] Fetch failed, using cached values: $e'.Log(_tag);
    }
  }

  AiQuickEntryConfig _read() {
    final enabled = _remoteConfig.getValue(enabledKey);
    final limit = _remoteConfig.getValue(dailyLimitKey);
    final config = AiQuickEntryConfig(
      hasCloudEnabled: _hasValue(enabled) ? enabled.asBool() : true,
      dailyCallLimit: _hasValue(limit) && limit.asInt() >= 0
          ? limit.asInt()
          : AiQuickEntryConfig.defaultDailyCallLimit,
    );
    '[AI_CONFIG] enabled=${config.hasCloudEnabled} dailyLimit=${config.dailyCallLimit}'
        .Log(_tag);
    return config;
  }

  /// False when the key has no value at all (not in the console).
  static bool _hasValue(RemoteConfigValue value) =>
      value.source != ValueSource.valueStatic;
}
