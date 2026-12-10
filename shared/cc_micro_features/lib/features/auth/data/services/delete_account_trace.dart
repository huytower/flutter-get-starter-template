import 'package:cc_sdk/export_cc_sdk.dart';

/// Records one step of the account deletion in the local log (`.Log()`).
/// Nothing is sent off the device: the temporary Slack report of each
/// deletion (which carried a masked email) was removed before release.
void traceDeleteAccount(String step) =>
    '[DeleteAccount] $step'.Log('FirebaseAuthRepositoryImpl');
