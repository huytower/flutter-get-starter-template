import 'dart:async';

import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ai_quick_entry_config.dart';
import 'ai_quick_entry_config_repository.dart';

/// Persists the cloud-LLM fallback's enabled flag and per-day call counter
/// (auto-resets when the stored date is no longer today), and applies the
/// remote policy ([AiQuickEntryConfig]: kill switch, daily cap).
@lazySingleton
class AiFallbackPreferenceDataSource {
  AiFallbackPreferenceDataSource(this._configRepository, this._attestation);

  final AiQuickEntryConfigRepository _configRepository;
  final CcAppAttestation _attestation;

  /// How long a verdict on the device is trusted before it is asked again.
  static const Duration deviceVerdictLifetime = Duration(minutes: 5);

  bool? _hasGenuineDevice;
  DateTime? _deviceVerdictAt;

  /// Whether the device passes app attestation (App Check), so the cloud AI
  /// will answer. Asked before a prompt is built or a daily call is spent: a
  /// device that fails would only get a 403 back. The verdict is kept for
  /// [deviceVerdictLifetime]; a failed token request counts as not genuine.
  Future<bool> hasGenuineDevice() async {
    final at = _deviceVerdictAt;
    final known = _hasGenuineDevice;
    if (known != null &&
        at != null &&
        DateTime.now().difference(at) < deviceVerdictLifetime) {
      return known;
    }
    try {
      await _attestation.getToken();
      markDeviceVerdict(isGenuine: true);
    } on Object {
      markDeviceVerdict(isGenuine: false);
    }
    return _hasGenuineDevice!;
  }

  /// Records what a call just proved (a 403 'App attestation failed').
  void markDeviceVerdict({required bool isGenuine}) {
    _hasGenuineDevice = isGenuine;
    _deviceVerdictAt = DateTime.now();
  }

  static const String _keyCallCountDate = 'ai_fallback_call_count_date';
  static const String _keyCallCount = 'ai_fallback_call_count';
  static const String _keyGeminiEnabled = 'ai_gemini_enabled';

  /// Daily cap on cloud-LLM calls until the remote policy is loaded.
  static const int defaultDailyCallLimit =
      AiQuickEntryConfig.defaultDailyCallLimit;

  final ValueNotifier<AiQuickEntryConfig?> _remoteConfig =
      ValueNotifier<AiQuickEntryConfig?>(null);
  Future<AiQuickEntryConfig>? _remoteConfigLoad;

  /// Live view of the remote policy for the widgets that show or hide AI
  /// entry; null while it is still loading (the first read starts here).
  ValueListenable<AiQuickEntryConfig?> get remoteConfigListenable {
    unawaited(loadRemoteConfig());
    return _remoteConfig;
  }

  /// Loads the remote policy once per app session; a failure keeps the
  /// [AiQuickEntryConfig] defaults.
  Future<AiQuickEntryConfig> loadRemoteConfig() =>
      _remoteConfigLoad ??= _loadRemoteConfig();

  Future<AiQuickEntryConfig> _loadRemoteConfig() async {
    final config =
        (await _configRepository.getConfig()).tryGetSuccess() ??
        const AiQuickEntryConfig();
    _remoteConfig.value = config;
    return config;
  }

  /// Whether the remote policy allows the cloud AI at all (kill switch,
  /// regions not rolled out yet).
  Future<bool> hasCloudEnabled() async =>
      (await loadRemoteConfig()).hasCloudEnabled;

  /// Cloud-LLM calls allowed per day under the loaded remote policy.
  int get dailyCallLimit =>
      _remoteConfig.value?.dailyCallLimit ?? defaultDailyCallLimit;

  /// Whether to enforce the daily limit.
  /// Defaults to [!kDebugMode] (bypassed in debug builds, enforced in release).
  @visibleForTesting
  bool enforceDailyLimit = !kDebugMode;

  /// Last known value of [hasGeminiEnabled]; null until it is first read.
  final ValueNotifier<bool?> _geminiEnabled = ValueNotifier<bool?>(null);

  /// Live view of [hasGeminiEnabled] for the widgets that lock the AI
  /// features until the user agrees. Null while the stored value is still
  /// loading (the first read starts here); updated by [setGeminiEnabled].
  ValueListenable<bool?> get geminiEnabledListenable {
    if (_geminiEnabled.value == null) unawaited(hasGeminiEnabled());
    return _geminiEnabled;
  }

  /// Whether the user agreed to share data with Gemini (Google). Opt-in:
  /// defaults to false, so nothing leaves the device until the user allows it
  /// in the AI consent sheet (App Store guidelines 5.1.1(i) / 5.1.2(i)).
  Future<bool> hasGeminiEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getBool(_keyGeminiEnabled) ?? false;
    _geminiEnabled.value = value;
    return value;
  }

  Future<void> setGeminiEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyGeminiEnabled, value);
    _geminiEnabled.value = value;
  }

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  /// Returns today's fallback-call count, transparently resetting to 0 if
  /// the last recorded call happened on an earlier day.
  Future<int> getTodayFallbackCount() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_keyCallCountDate) != _todayKey()) return 0;
    return prefs.getInt(_keyCallCount) ?? 0;
  }

  Future<bool> hasUnderDailyLimit() async {
    if (!enforceDailyLimit) return true;
    await loadRemoteConfig();
    return await getTodayFallbackCount() < dailyCallLimit;
  }

  Future<void> incrementTodayFallbackCount() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _todayKey();
    final current = prefs.getString(_keyCallCountDate) == today
        ? prefs.getInt(_keyCallCount) ?? 0
        : 0;
    await prefs.setString(_keyCallCountDate, today);
    await prefs.setInt(_keyCallCount, current + 1);
  }

  /// Future-chain mutex serializing [tryConsumeDailyCall]. Nothing may
  /// await between reading and replacing [_lock], or the chain stops
  /// serializing.
  Future<void> _lock = Future.value();

  /// Atomically checks-and-increments the daily call count — a plain
  /// [hasUnderDailyLimit] + [incrementTodayFallbackCount] pair would let two
  /// overlapping callers both read the same pre-increment count and both
  /// slip through over the cap. Returns false, count untouched, once the
  /// cap is reached for today.
  Future<bool> tryConsumeDailyCall() async {
    if (!enforceDailyLimit) return true;
    // Before taking the lock: nothing may await between reading and
    // replacing [_lock].
    await loadRemoteConfig();
    final previous = _lock;
    final completer = Completer<void>();
    _lock = completer.future;
    await previous;
    try {
      final count = await getTodayFallbackCount();
      if (count >= dailyCallLimit) return false;
      await incrementTodayFallbackCount();
      return true;
    } finally {
      completer.complete();
    }
  }
}
