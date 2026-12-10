import 'package:cc_micro_features/features/auth/domain/auth_failures.dart';
import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:injectable/injectable.dart';
import 'package:multiple_result/multiple_result.dart';

import '../mappers/firebase_user_mapper.dart';
import 'delete_account_trace.dart';
import 'deletion_reauthenticator.dart';

/// Deletes the signed-in account: re-authenticates where Firebase demands it
/// (Apple sheet with token revoke, Google sheet), runs the caller's data
/// cleanup, then deletes the Firebase user.
@lazySingleton
class AccountDeletion {
  AccountDeletion(this._firebaseAuth, this._reauth);

  final firebase_auth.FirebaseAuth _firebaseAuth;
  final DeletionReauthenticator _reauth;

  static const String _tag = 'FirebaseAuthRepositoryImpl';

  Future<Result<Unit, CcFailure>> delete({
    Future<void> Function()? beforeDelete,
  }) async {
    final result = await _run(beforeDelete: beforeDelete);
    final outcome = switch (result) {
      Success() => 'deleted',
      Error(error: AuthCancelledFailure()) => 'cancelled by the user',
      Error(:final error) => 'failed: ${error.runtimeType} ${error.message}',
    };
    '[DeleteAccount] outcome: $outcome'.Log(_tag);
    return result;
  }

  Future<Result<Unit, CcFailure>> _run({
    Future<void> Function()? beforeDelete,
  }) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) {
        traceDeleteAccount('stop | not signed in');
        return const Error(CcUnauthorizedFailure('Not logged in'));
      }

      final providerIds = user.providerData.map((p) => p.providerId).toSet();
      final hasApple = providerIds.contains('apple.com');
      final hasGoogle = providerIds.contains('google.com');
      final signInProvider = await _currentSignInProvider(user);
      traceDeleteAccount(
        'start | account=${_reauth.maskEmail(user.email)} '
        'providers=${providerIds.join(',')} signedInWith=$signInProvider',
      );

      // Apple linked (signed in with Apple or Google): the Apple sheet, to
      // revoke the token (guideline 5.1.1(v)), only once Apple confirms this
      // device's Apple ID is the linked one — the sheet always shows the
      // device's Apple ID. Unconfirmed (other Apple ID, revoked, Android): no
      // sheet. For a non-Apple sign-in a failed Apple step falls back to the
      // path below instead of failing the deletion (the 24/11 failure).
      var hasAppleReauthenticated = false;
      if (hasApple && await _reauth.canConfirmAppleOnThisDevice(user)) {
        final failure = await _reauth.reauthenticateAndRevokeApple(user);
        if (failure == null) {
          hasAppleReauthenticated = true;
        } else if (failure is AuthCancelledFailure ||
            signInProvider == 'apple.com') {
          return Error(failure);
        } else {
          traceDeleteAccount(
            'Apple step failed (${failure.message}) | continuing',
          );
        }
      } else if (hasApple) {
        traceDeleteAccount(
          'Apple linked, not confirmable here | Apple token NOT revoked',
        );
      }

      // Re-authenticate BEFORE [beforeDelete] removes the user's data (Firebase
      // refuses old sign-ins), so a cancelled sheet never leaves an account
      // without its data.
      if (!hasAppleReauthenticated) {
        final hasRecentLogin = await _hasRecentLogin(user);
        traceDeleteAccount('recent login: $hasRecentLogin');
        if (!hasRecentLogin && hasGoogle) {
          final reauth = await _reauth.reauthenticateWithGoogle(user);
          if (reauth != null) return Error(reauth);
        }
      }

      if (beforeDelete != null) {
        try {
          traceDeleteAccount('deleting app data');
          await beforeDelete();
          traceDeleteAccount('app data deleted');
        } catch (e) {
          traceDeleteAccount('stop | app data delete failed: $e');
          return Error(CcServerFailure('Could not delete your data: $e'));
        }
      }

      try {
        await user.delete();
      } on firebase_auth.FirebaseAuthException catch (e) {
        traceDeleteAccount('user.delete() failed | code=${e.code}');
        if (e.code != 'requires-recent-login') {
          return Error(FirebaseUserMapper.mapLinkException(e));
        }
        // Google can be re-authenticated in place; phone/email cannot without
        // a dedicated flow, so those get a localized "log in again" message.
        if (!hasGoogle || hasAppleReauthenticated) {
          return const Error(RecentLoginRequiredFailure());
        }
        final reauth = await _reauth.reauthenticateWithGoogle(user);
        if (reauth != null) return Error(reauth);
        try {
          await user.delete();
        } on firebase_auth.FirebaseAuthException catch (retry) {
          traceDeleteAccount('user.delete() retry failed | code=${retry.code}');
          return Error(FirebaseUserMapper.mapLinkException(retry));
        }
      }

      traceDeleteAccount('user.delete() ok');
      return const Success(unit);
    } catch (e) {
      traceDeleteAccount('stop | unexpected error: $e');
      return Error(CcUnknownFailure('Delete account failed: $e'));
    }
  }

  /// The provider used for the current sign-in (`google.com`, `apple.com`,
  /// `phone`, ...), read from the ID token. Null when it cannot be read.
  Future<String?> _currentSignInProvider(firebase_auth.User user) async {
    try {
      return (await user.getIdTokenResult()).signInProvider;
    } catch (e) {
      traceDeleteAccount('could not read the sign-in provider: $e');
      return null;
    }
  }

  /// Whether [user] signed in recently enough for Firebase to allow deleting
  /// the account (Firebase's limit is about 5 minutes; 5 leaves a margin).
  /// When the sign-in time cannot be read, re-authenticating is the safe
  /// answer.
  Future<bool> _hasRecentLogin(firebase_auth.User user) async {
    try {
      final tokenResult = await user.getIdTokenResult(true);
      final authTime = tokenResult.authTime;
      if (authTime == null) return false;
      final nowUtc = DateTime.now().toUtc();
      final authTimeUtc = authTime.toUtc();
      return nowUtc.difference(authTimeUtc).abs() < const Duration(minutes: 5);
    } catch (e) {
      traceDeleteAccount('error checking recent login: $e');
      return false;
    }
  }
}
