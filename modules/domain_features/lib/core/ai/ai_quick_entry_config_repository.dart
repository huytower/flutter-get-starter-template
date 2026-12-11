import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:multiple_result/multiple_result.dart';

import 'ai_quick_entry_config.dart';

/// Source of [AiQuickEntryConfig]. Implemented in `data_config` (Firebase
/// Remote Config); the last fetched values survive restarts and offline use.
abstract interface class AiQuickEntryConfigRepository {
  Future<Result<AiQuickEntryConfig, CcFailure>> getConfig();
}
