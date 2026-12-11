import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/ai/ai_quick_entry_config.dart';
import 'package:domain_features/core/ai/ai_quick_entry_config_repository.dart';
import 'package:multiple_result/multiple_result.dart';

/// [AiQuickEntryConfigRepository] returning a fixed remote policy (the
/// defaults unless given), or failing like an unreachable Remote Config.
class FixedAiQuickEntryConfig implements AiQuickEntryConfigRepository {
  const FixedAiQuickEntryConfig([
    this.config = const AiQuickEntryConfig(),
    this.hasFailure = false,
  ]);

  final AiQuickEntryConfig config;
  final bool hasFailure;

  @override
  Future<Result<AiQuickEntryConfig, CcFailure>> getConfig() async =>
      hasFailure ? const Error(CcUnknownFailure('offline')) : Success(config);
}
