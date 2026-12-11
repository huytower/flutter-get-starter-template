import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/contracts/navigation_bar_visibility_provider.dart';
import 'quick_entry_analytics.dart';
import 'quick_entry_batch_committer.dart';
import 'quick_entry_parser.dart';

/// The services behind quick entry, grouped by concern. A form controller that
/// owns a [QuickEntrySession] takes this through its constructor and exposes it
/// as `quickEntryHandler`.
@injectable
class QuickEntryHandler {
  QuickEntryHandler(
    this.parser,
    this.speech,
    this.committer,
    this.analytics,
    this.navigationBar,
  );

  final QuickEntryParser parser;
  final CcSpeechRecognizer speech;
  final QuickEntryBatchCommitter committer;
  final QuickEntryAnalytics analytics;

  /// Keeps the navigation bar away while a dictation or a parse runs.
  final NavigationBarVisibilityProvider navigationBar;
}
