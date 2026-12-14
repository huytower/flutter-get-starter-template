/// Remote policy for AI quick entry, set per audience in Firebase Remote
/// Config (country, app version, rollout percentile are console conditions),
/// so it reaches installed builds without a release.
class AiQuickEntryConfig {
  const AiQuickEntryConfig({
    this.hasCloudEnabled = true,
    this.dailyCallLimit = defaultDailyCallLimit,
  });

  /// Daily cap on cloud AI calls per device when Remote Config has no value.
  static const int defaultDailyCallLimit = 15;

  /// Whether the cloud AI (Gemini) may be called at all — the kill switch and
  /// the rollout gate for new regions.
  final bool hasCloudEnabled;

  /// Cloud AI calls allowed per device per day.
  final int dailyCallLimit;
}
