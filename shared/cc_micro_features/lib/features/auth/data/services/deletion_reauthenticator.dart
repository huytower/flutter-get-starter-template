import 'package:cc_micro_features/features/auth/domain/auth_failures.dart';
import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:injectable/injectable.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import 'apple_credential_provider.dart';
import 'delete_account_trace.dart';
import 'google_credential_provider.dart';

/// The re-authentication steps of an account deletion: the Apple sheet (with
/// token revoke) and the Google sheet, each checked to be the account's own.
@lazySingleton
class DeletionReauthenticator {
  DeletionReauthenticator(this._firebaseAuth, this._google, this._apple);

  final firebase_auth.FirebaseAuth _firebaseAuth;
  final GoogleCredentialProvider _google;
  final AppleCredentialProvider _apple;

  /// `mi***@gmail.com` — enough to tell accounts apart in logs and Slack
  /// without sending the full address.
  String maskEmail(String? email) {
    if (email == null || email.isEmpty) return '(none)';
    final at = email.indexOf('@');
    if (at <= 0) return '***';
    final visible = at < 2 ? email.substring(0, at) : email.substring(0, 2);
    return '$visible***${email.substring(at)}';
  }

  /// Whether the Apple ID signed in on this device is the one linked to
  /// [user], so the Apple sheet confirms the same account that is deleted.
  ///
  /// - authorized: same Apple ID → confirm with Apple and revoke.
  /// - revoked: the user already removed the app from their Apple ID → there
  ///   is no token left to revoke.
  /// - not found: the link belongs to a different Apple ID → the Apple sheet
  ///   would show that other Apple ID, so it is not shown.
  ///
  /// Fails closed: when the linked Apple ID cannot be read or Apple cannot
  /// answer (no native credential-state API, e.g. Android), the Apple sheet is
  /// NOT shown. Showing it on a guess is exactly what put an unrelated Apple
  /// ID in front of the user.
  Future<bool> canConfirmAppleOnThisDevice(firebase_auth.User user) async {
    final linkedAppleId = _linkedAppleId(user);
    if (linkedAppleId == null) {
      traceDeleteAccount(
        'Apple check: linked Apple ID unknown | no Apple sheet',
      );
      return false;
    }

    final CredentialState state;
    try {
      state = await SignInWithApple.getCredentialState(linkedAppleId);
    } catch (e) {
      traceDeleteAccount(
        'Apple check: credential state unavailable ($e) | no Apple sheet',
      );
      return false;
    }
    traceDeleteAccount('Apple check: linked Apple ID on this device is $state');
    return state == CredentialState.authorized;
  }

  /// Apple's user identifier linked to [user], or null when not available.
  String? _linkedAppleId(firebase_auth.User user) {
    for (final p in user.providerData) {
      if (p.providerId != 'apple.com') continue;
      final uid = p.uid;
      if (uid != null && uid.isNotEmpty) return uid;
    }
    return null;
  }

  /// Re-authenticates [user] with a fresh Apple authorization, then revokes the
  /// Apple token. Returns a failure to abort the deletion (user cancelled or
  /// re-authentication failed), or null to continue.
  ///
  /// A failed revoke does NOT block the deletion — the user asked to leave and
  /// a broken Apple key setup in Firebase must not trap them — but it is
  /// recorded in the local log (`[DeleteAccount]`) so the gap is visible.
  Future<CcFailure?> reauthenticateAndRevokeApple(
    firebase_auth.User user,
  ) async {
    traceDeleteAccount('showing the Apple sheet');
    final appleResult = await _apple.getCredential(requestProfile: false);
    if (appleResult.isError()) {
      traceDeleteAccount(
        'stop | Apple sheet: ${appleResult.tryGetError()?.message}',
      );
      return appleResult.tryGetError();
    }
    final apple = appleResult.tryGetSuccess()!;

    // Defense in depth: never send Firebase a credential for another Apple ID.
    final isSameAppleId = _apple.lastUserId == _linkedAppleId(user);
    traceDeleteAccount(
      'Apple sheet returned the linked Apple ID: $isSameAppleId',
    );
    if (!isSameAppleId) {
      return ReauthAccountMismatchFailure(_accountLabel(user));
    }

    final reauth = await _reauthenticate(user, apple.credential);
    traceDeleteAccount('Apple re-authentication: ${reauth?.message ?? 'ok'}');
    if (reauth != null) return reauth;

    try {
      await _firebaseAuth.revokeTokenWithAuthorizationCode(
        apple.authorizationCode,
      );
      traceDeleteAccount('Apple token revoked');
    } catch (e) {
      traceDeleteAccount(
        'Apple token revoke FAILED, deletion continues | error=$e | check the '
        'Apple provider setup (Team ID, Key ID, private key) in Firebase '
        'Console > Authentication',
      );
    }
    return null;
  }

  /// Re-authenticates [user] through the Google sheet. The Google sheet lets
  /// the user pick any Google account on the device, so the picked account is
  /// checked against the account's own Google identity first.
  Future<CcFailure?> reauthenticateWithGoogle(firebase_auth.User user) async {
    traceDeleteAccount('showing the Google sheet');
    final credResult = await _google.getCredential();
    if (credResult.isError()) {
      traceDeleteAccount(
        'stop | Google sheet: ${credResult.tryGetError()?.message}',
      );
      return credResult.tryGetError();
    }

    final expected = _linkedGoogleEmail(user);
    final picked = _google.lastEmail;
    final isSameAccount =
        expected == null ||
        (picked != null && picked.toLowerCase() == expected.toLowerCase());
    traceDeleteAccount(
      'Google sheet picked ${maskEmail(picked)}, expected '
      '${maskEmail(expected)} | same account: $isSameAccount',
    );
    if (!isSameAccount) {
      await _google.signOut();
      return ReauthAccountMismatchFailure(_accountLabel(user));
    }

    final failure = await _reauthenticate(user, credResult.tryGetSuccess()!);
    traceDeleteAccount('Google re-authentication: ${failure?.message ?? 'ok'}');
    return failure;
  }

  /// Email of the Google identity linked to [user], or null when unknown.
  String? _linkedGoogleEmail(firebase_auth.User user) {
    for (final p in user.providerData) {
      if (p.providerId != 'google.com') continue;
      final email = p.email;
      if (email != null && email.isNotEmpty) return email;
    }
    return null;
  }

  /// How the signed-in account is named to the user: email, else phone.
  String _accountLabel(firebase_auth.User user) {
    final email = user.email ?? _linkedGoogleEmail(user);
    if (email != null && email.isNotEmpty) return email;
    return user.phoneNumber ?? '';
  }

  Future<CcFailure?> _reauthenticate(
    firebase_auth.User user,
    firebase_auth.AuthCredential credential,
  ) async {
    try {
      await user.reauthenticateWithCredential(credential);
      return null;
    } on firebase_auth.FirebaseAuthException catch (e) {
      return CcServerFailure(e.message ?? 'Re-authentication failed');
    } catch (e) {
      return CcUnknownFailure('Re-authentication failed: $e');
    }
  }
}
