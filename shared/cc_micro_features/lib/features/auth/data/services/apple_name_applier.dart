import 'package:catcher_2/catcher_2.dart';
import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:injectable/injectable.dart';
import 'package:multiple_result/multiple_result.dart';

import '../mappers/firebase_user_mapper.dart';
import 'apple_credential_provider.dart';
import 'pending_apple_name_store.dart';

/// Apple only returns the user's name on the FIRST authorization of the app
/// and Firebase does not copy it into the profile, so it must be saved here.
/// Without this the profile shows an empty name and the app ends up asking
/// the user for information Apple already provided (App Review guideline 4,
/// Sign in with Apple design requirements).
@lazySingleton
class AppleNameApplier {
  AppleNameApplier(this._firebaseAuth, this._pendingName, this._credentials);

  final firebase_auth.FirebaseAuth _firebaseAuth;
  final PendingAppleNameStore _pendingName;
  final AppleCredentialProvider _credentials;

  static const String _tag = 'FirebaseAuthRepositoryImpl';

  /// Best effort: a failure to store the name must never fail the sign-in.
  ///
  /// [isNewUser] is whether the sign-in created the account (or the link
  /// attached the provider for the first time); null when unknown.
  Future<Result<CcUserEntity, CcFailure>> apply(
    CcUserEntity signedIn,
    String? receivedName, {
    required String flow,
    required bool? isNewUser,
  }) async {
    // Apple sends the name once. A name kept from an earlier attempt that never
    // reached the account (sign-in failed/cancelled after Apple answered) is
    // used when this response carries none.
    final appleSentName = receivedName != null && receivedName.isNotEmpty;
    final fullName = appleSentName ? receivedName : await _pendingName.read();
    final hasAppleName = fullName != null && fullName.isNotEmpty;
    final hasAccountName = (_firebaseAuth.currentUser?.displayName ?? '')
        .trim()
        .isNotEmpty;
    '[AppleName] flow=$flow isNewUser=$isNewUser | Apple sent a name: $appleSentName | name available (incl. kept): $hasAppleName | account already has a name: $hasAccountName'
        .Log(_tag);
    // A RETURNING user (existing account) never gets a name or email from
    // Apple — that is Apple's documented behaviour, not a fault, so it is only
    // logged locally. Slack is reserved for the real anomaly: a brand-new
    // Apple authorization (new account / newly linked provider) that came back
    // with no name, and no name kept from an earlier attempt either.
    if (!hasAppleName && !hasAccountName && isNewUser == true) {
      _reportDiagnostics(
        stage: 'first-auth-without-name',
        flow: flow,
        isNewUser: isNewUser,
        user: _firebaseAuth.currentUser,
        entity: signedIn,
        appleSentName: appleSentName,
      );
    }
    if (!hasAppleName) return Success(signedIn);
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) return Success(signedIn);
      if (hasAccountName) {
        await _pendingName.clear();
        return Success(signedIn);
      }
      await user.updateDisplayName(fullName);
      await user.reload();
      await _pendingName.clear();
      final refreshed = _firebaseAuth.currentUser ?? user;
      '[AppleName] Saved the Apple name to the account'.Log(_tag);
      return Success(FirebaseUserMapper.toEntity(refreshed));
    } catch (e, stack) {
      // Reported (not just logged) so a name that silently fails to save shows
      // up in Crashlytics instead of leaving the profile blank.
      Catcher2.reportCheckedError(
        Exception(
          '[AppleName] Could not store the Apple full name | flow=$flow '
          'isNewUser=$isNewUser | error=$e',
        ),
        stack,
      );
      return Success(signedIn);
    }
  }

  /// Sends a PRIVACY-SAFE trace to the crash Slack channel (through the
  /// existing Catcher2 handler) so a missing Apple name can be diagnosed on a
  /// real device. It carries only yes/no flags and provider ids — never the
  /// name, email, phone or uid.
  void _reportDiagnostics({
    required String stage,
    required String flow,
    required bool? isNewUser,
    required firebase_auth.User? user,
    required CcUserEntity entity,
    required bool appleSentName,
  }) {
    try {
      bool has(String? v) => (v ?? '').trim().isNotEmpty;
      final providers = user?.providerData ?? const [];
      final report = [
        '[AppleName][Diag] stage=$stage',
        'flow=$flow isNewUser=$isNewUser',
        'appleSentName=$appleSentName (${_credentials.lastNameFlags})',
        'user.displayName=${has(user?.displayName)}',
        'user.photoURL=${has(user?.photoURL)}',
        'providers=${providers.map((p) => p.providerId).join(',')}',
        'providerDisplayName=${providers.map((p) => '${p.providerId}:${has(p.displayName)}').join(',')}',
        'entity.firstName=${has(entity.firstName)}',
        'entity.lastName=${has(entity.lastName)}',
        'entity.avatar=${has(entity.avatarUrl)}',
        'accountAgeSec=${user?.metadata.creationTime == null || user?.metadata.lastSignInTime == null ? -1 : user!.metadata.lastSignInTime!.difference(user.metadata.creationTime!).inSeconds}',
        'ts=${DateTime.now().millisecondsSinceEpoch}',
      ].join(' | ');
      Catcher2.reportCheckedError(Exception(report), StackTrace.current);
    } catch (_) {
      // Diagnostics must never affect the sign-in.
    }
  }
}
