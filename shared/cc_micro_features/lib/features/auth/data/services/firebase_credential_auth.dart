import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:injectable/injectable.dart';
import 'package:multiple_result/multiple_result.dart';

import '../mappers/firebase_user_mapper.dart';

/// Signs in with, or links, a Firebase credential and maps the result.
@lazySingleton
class FirebaseCredentialAuth {
  FirebaseCredentialAuth(this._firebaseAuth);

  final firebase_auth.FirebaseAuth _firebaseAuth;

  /// Whether the last Firebase sign-in created a new account, or the last link
  /// attached a provider for the first time. Null when unknown. Separates a
  /// first Apple authorization (name expected) from a returning user (Apple
  /// never resends the name).
  bool? lastIsNewUser;

  Future<Result<CcUserEntity, CcFailure>> signIn(
    firebase_auth.AuthCredential credential,
  ) async {
    try {
      final userCredential = await _firebaseAuth.signInWithCredential(
        credential,
      );
      final user = userCredential.user;
      lastIsNewUser = userCredential.additionalUserInfo?.isNewUser;

      return switch (user) {
        firebase_auth.User u => Success(FirebaseUserMapper.toEntity(u)),
        _ => const Error(CcUnauthorizedFailure('Login failed')),
      };
    } on firebase_auth.FirebaseAuthException catch (e) {
      return Error(CcServerFailure(e.message ?? 'Server error'));
    } catch (_) {
      return const Error(CcUnknownFailure('Sign in failed'));
    }
  }

  Future<Result<CcUserEntity, CcFailure>> link(
    firebase_auth.AuthCredential credential,
  ) async {
    try {
      final current = _firebaseAuth.currentUser;
      if (current == null) {
        return const Error(CcUnauthorizedFailure('Login failed'));
      }
      final userCredential = await current.linkWithCredential(credential);
      final user = userCredential.user ?? current;
      // A successful link attaches the provider for the first time.
      lastIsNewUser = true;

      return Success(FirebaseUserMapper.toEntity(user));
    } on firebase_auth.FirebaseAuthException catch (e) {
      if (e.code == 'credential-already-in-use') {
        // The credential is already linked to another Firebase user.
        // Sign in with the credential to switch to that user.
        try {
          final newCredential = await _firebaseAuth.signInWithCredential(
            credential,
          );
          final newUser = newCredential.user;
          // Switched to an existing account: a returning user.
          lastIsNewUser = false;
          if (newUser != null) {
            return Success(FirebaseUserMapper.toEntity(newUser));
          }
          return const Error(CcUnauthorizedFailure('Login failed'));
        } catch (signInError) {
          return Error(CcUnknownFailure('Sign in conflict: $signInError'));
        }
      }
      return Error(FirebaseUserMapper.mapLinkException(e));
    } catch (e) {
      return Error(CcUnknownFailure('Link account failed: $e'));
    }
  }
}
