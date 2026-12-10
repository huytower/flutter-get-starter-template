import 'dart:convert';
import 'dart:math';

import 'package:catcher_2/catcher_2.dart';
import 'package:cc_micro_features/features/auth/domain/auth_failures.dart';
import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:injectable/injectable.dart';
import 'package:multiple_result/multiple_result.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import 'pending_apple_name_store.dart';

/// What the Apple sheet returned: the Firebase credential, the full name
/// (first sign-in only) and the one-time authorization code (needed to revoke
/// the token on account deletion).
typedef AppleCredentialResult = ({
  firebase_auth.AuthCredential credential,
  String? fullName,
  String authorizationCode,
});

/// Runs the Apple Sign-In "dance" and returns a Firebase credential.
@lazySingleton
class AppleCredentialProvider {
  AppleCredentialProvider(this._pendingName);

  final PendingAppleNameStore _pendingName;

  /// Presence flags of the last Apple credential's name parts (never the
  /// values), kept only for the name diagnostics.
  String lastNameFlags = 'n/a';

  /// Apple's stable user id of the last credential.
  String? get lastUserId => _pendingName.lastAppleUserId;

  /// [requestProfile] asks Apple for the name and email. Re-authentication
  /// before account deletion passes false, so Apple shows a plain "continue
  /// with your Apple ID" confirmation instead of a sign-up sheet that offers to
  /// share or hide the email (which reads as a new sign-in, not a delete step).
  Future<Result<AppleCredentialResult, CcFailure>> getCredential({
    bool requestProfile = true,
  }) async {
    try {
      final hasAvailable = await SignInWithApple.isAvailable();
      if (!hasAvailable) {
        final err = Exception(
          '[AppleSignInTrace] Step 1: SignInWithApple.isAvailable() returned FALSE on this device',
        );
        Catcher2.reportCheckedError(err, StackTrace.current);
        return const Error(
          CcUnauthorizedFailure(
            'Apple Sign-In is not supported on this device',
          ),
        );
      }

      final rawNonce = _generateNonce();
      final nonce = _sha256ofString(rawNonce);

      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: requestProfile
            ? const [
                AppleIDAuthorizationScopes.email,
                AppleIDAuthorizationScopes.fullName,
              ]
            : const [],
        nonce: nonce,
      );

      if (appleCredential.identityToken == null) {
        final err = Exception(
          '[AppleSignInTrace] Step 2: Apple identityToken is NULL in response',
        );
        Catcher2.reportCheckedError(err, StackTrace.current);
        return const Error(CcUnknownFailure('Apple identity token missing'));
      }

      final credential = firebase_auth.OAuthProvider(
        'apple.com',
      ).credential(idToken: appleCredential.identityToken, rawNonce: rawNonce);

      _pendingName.lastAppleUserId = appleCredential.userIdentifier;
      final fullName = _appleFullName(appleCredential);
      // Keep the name the moment Apple hands it over: it is never sent again,
      // so it must survive a failure in any later step.
      if (fullName != null) await _pendingName.save(fullName);
      return Success((
        credential: credential,
        fullName: fullName,
        authorizationCode: appleCredential.authorizationCode,
      ));
    } on SignInWithAppleAuthorizationException catch (e, stack) {
      if (e.code == AuthorizationErrorCode.canceled) {
        return const Error(AuthCancelledFailure());
      }
      final traceErr = Exception(
        '[AppleSignInTrace] Authorization Failed | Code: ${e.code} | Message: ${e.message}',
      );
      Catcher2.reportCheckedError(traceErr, stack);
      if (e.code == AuthorizationErrorCode.unknown) {
        return const Error(AppleVerificationFailure());
      }
      return Error(CcServerFailure('Apple Sign-In failed: ${e.message}'));
    } catch (e, stack) {
      final traceErr = Exception('[AppleSignInTrace] Unexpected Error: $e');
      Catcher2.reportCheckedError(traceErr, stack);
      return Error(
        CcUnknownFailure('An error occurred during Apple authentication: $e'),
      );
    }
  }

  /// Joins the given/family name Apple returned; null when Apple sent none.
  String? _appleFullName(AuthorizationCredentialAppleID credential) {
    lastNameFlags =
        'email=${(credential.email ?? '').trim().isNotEmpty} '
        'given=${(credential.givenName ?? '').trim().isNotEmpty} '
        'family=${(credential.familyName ?? '').trim().isNotEmpty}';
    final parts = [
      credential.givenName,
      credential.familyName,
    ].whereType<String>().map((s) => s.trim()).where((s) => s.isNotEmpty);
    final name = parts.join(' ');
    return name.isEmpty ? null : name;
  }

  String _generateNonce([int length = 32]) {
    const charset =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz';
    final random = Random.secure();
    return List.generate(
      length,
      (_) => charset[random.nextInt(charset.length)],
    ).join();
  }

  String _sha256ofString(String input) {
    final bytes = utf8.encode(input);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }
}
