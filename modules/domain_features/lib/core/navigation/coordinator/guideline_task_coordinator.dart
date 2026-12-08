import 'package:flutter/widgets.dart';

/// Takes the user straight to where an onboarding step is confirmed: the
/// sheet to submit, or the entry form on the Transaction tab. Implemented by
/// the App orchestrator (`modules/bridge`).
///
/// The steps the profile does itself (birth year, categories) are not handled
/// here.
///
/// ```dart
/// getIt<GuidelineTaskCoordinator>().open(context, 'budget_limit');
/// ```
abstract interface class GuidelineTaskCoordinator {
  Future<void> open(BuildContext context, String taskId);
}
