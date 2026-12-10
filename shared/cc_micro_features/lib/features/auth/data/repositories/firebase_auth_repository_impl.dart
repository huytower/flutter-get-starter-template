import 'dart:async';

import 'package:cc_micro_features/features/auth/domain/phone_auth_status.dart';
import 'package:cc_micro_features/features/auth/domain/repositories/auth_repository.dart';
import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:injectable/injectable.dart';
import 'package:multiple_result/multiple_result.dart';

import '../mappers/firebase_user_mapper.dart';
import '../services/account_deletion.dart';
import '../services/apple_sign_in.dart';
import '../services/firebase_credential_auth.dart';
import '../services/google_credential_provider.dart';

/// Semantic token for the default server-failure message.
/// Plain English default so this project-blind repository never depends on
/// the `message` module.
const String _serverError = 'Server error. Please try again later.';

@LazySingleton(as: AuthRepository)
class FirebaseAuthRepositoryImpl implements AuthRepository {
  FirebaseAuthRepositoryImpl(
    this._firebaseAuth,
    this._google,
    this._credentialAuth,
    this._appleSignIn,
    this._accountDeletion,
  );

  final firebase_auth.FirebaseAuth _firebaseAuth;
  final GoogleCredentialProvider _google;
  final FirebaseCredentialAuth _credentialAuth;
  final AppleSignIn _appleSignIn;
  final AccountDeletion _accountDeletion;

  @override
  Future<Result<CcUserEntity, CcFailure>> signInWithEmail(
    String email,
    String password,
  ) {
    return _signInDirect(
      () => _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      ),
    );
  }

  @override
  Future<Result<CcUserEntity, CcFailure>> signInAnonymously() {
    return _signInDirect(_firebaseAuth.signInAnonymously);
  }

  Future<Result<CcUserEntity, CcFailure>> _signInDirect(
    Future<firebase_auth.UserCredential> Function() signIn,
  ) async {
    try {
      final user = (await signIn()).user;
      if (user != null) {
        return Success(FirebaseUserMapper.toEntity(user));
      } else {
        return const Error(CcUnauthorizedFailure('Login failed'));
      }
    } on firebase_auth.FirebaseAuthException catch (e) {
      return Error(CcServerFailure(e.message ?? 'Server error'));
    } catch (_) {
      return const Error(CcUnknownFailure('An error occurred'));
    }
  }

  @override
  Future<Result<CcUserEntity, CcFailure>> signInWithGoogle() async {
    final credResult = await _google.getCredential();

    return credResult.when(
      (credential) async {
        return _credentialAuth.signIn(credential);
      },
      (failure) {
        return Error(failure);
      },
    );
  }

  @override
  Future<Result<CcUserEntity, CcFailure>> signInWithApple() =>
      _appleSignIn.signIn();

  @override
  Stream<PhoneAuthStatus> verifyPhoneNumber({required String phoneNumber}) {
    return _verifyPhone(
      phoneNumber,
      onAutoVerified: _credentialAuth.signIn,
      closesOnAutoRetrievalTimeout: false,
    );
  }

  @override
  Stream<PhoneAuthStatus> verifyPhoneNumberForLinking({
    required String phoneNumber,
  }) {
    // Link, not sign in — auto-retrieval must not replace the session.
    return _verifyPhone(
      phoneNumber,
      onAutoVerified: _credentialAuth.link,
      closesOnAutoRetrievalTimeout: true,
    );
  }

  Stream<PhoneAuthStatus> _verifyPhone(
    String phoneNumber, {
    required Future<Result<CcUserEntity, CcFailure>> Function(
      firebase_auth.AuthCredential credential,
    )
    onAutoVerified,
    required bool closesOnAutoRetrievalTimeout,
  }) {
    final controller = StreamController<PhoneAuthStatus>();

    void onStatus(PhoneAuthStatus status) {
      if (!controller.isClosed) {
        controller.add(status);
        if (status is PhoneAuthStatusCompleted ||
            status is PhoneAuthStatusFailed ||
            (closesOnAutoRetrievalTimeout &&
                status is PhoneAuthStatusAutoRetrievalTimeout)) {
          controller.close();
        }
      }
    }

    _firebaseAuth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      verificationCompleted: (credential) async {
        final result = await onAutoVerified(credential);
        result.when(
          (u) => onStatus(PhoneAuthStatusCompleted(u)),
          (f) => onStatus(PhoneAuthStatusFailed(f)),
        );
      },
      verificationFailed: (e) {
        onStatus(
          PhoneAuthStatusFailed(CcServerFailure(e.message ?? _serverError)),
        );
      },
      codeSent: (id, token) {
        onStatus(PhoneAuthStatusCodeSent(id, token));
      },
      codeAutoRetrievalTimeout: (id) {
        onStatus(PhoneAuthStatusAutoRetrievalTimeout(id));
      },
    );

    return controller.stream;
  }

  @override
  Future<Result<CcUserEntity, CcFailure>> signInWithPhoneNumber({
    required String verificationId,
    required String smsCode,
  }) async {
    return _credentialAuth.signIn(
      firebase_auth.PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      ),
    );
  }

  @override
  Future<Result<Unit, CcFailure>> signOut() async {
    try {
      await Future.wait([_firebaseAuth.signOut(), _google.signOut()]);
      return const Success(unit);
    } catch (_) {
      return const Error(CcUnknownFailure('An error occurred'));
    }
  }

  @override
  Future<Result<CcUserEntity?, CcFailure>> getCurrentUser() async {
    try {
      final user = _firebaseAuth.currentUser;
      return Success(user != null ? FirebaseUserMapper.toEntity(user) : null);
    } catch (_) {
      return const Error(CcUnknownFailure('An error occurred'));
    }
  }

  @override
  Stream<CcUserEntity?> authStateChanges() {
    // userChanges() (not authStateChanges()) so a profile-only update — e.g. the
    // Apple full name saved right after sign-in, or a display-name edit — also
    // reaches the session. distinct() drops the repeats it adds (token
    // refreshes), since the entity is value-compared.
    return _firebaseAuth.userChanges().map((user) {
      return user != null ? FirebaseUserMapper.toEntity(user) : null;
    }).distinct();
  }

  @override
  Future<Result<CcUserEntity, CcFailure>> updateDisplayName(String name) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) {
        return const Error(CcUnauthorizedFailure('Login failed'));
      }
      await user.updateDisplayName(name);
      await user.reload();
      final refreshed = _firebaseAuth.currentUser ?? user;
      return Success(FirebaseUserMapper.toEntity(refreshed));
    } on firebase_auth.FirebaseAuthException catch (e) {
      return Error(CcServerFailure(e.message ?? 'Server error'));
    } catch (_) {
      return const Error(CcUnknownFailure('An error occurred'));
    }
  }

  @override
  Future<Result<CcUserEntity, CcFailure>> linkWithGoogle() async {
    final credResult = await _google.getCredential();

    return credResult.when((credential) async {
      return _credentialAuth.link(credential);
    }, (failure) => Error(failure));
  }

  @override
  Future<Result<CcUserEntity, CcFailure>> linkWithApple() =>
      _appleSignIn.link();

  @override
  Future<Result<CcUserEntity, CcFailure>> linkWithPhoneNumber({
    required String verificationId,
    required String smsCode,
  }) {
    return _credentialAuth.link(
      firebase_auth.PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      ),
    );
  }

  @override
  Future<Result<Unit, CcFailure>> deleteAccount({
    Future<void> Function()? beforeDelete,
  }) {
    return _accountDeletion.delete(beforeDelete: beforeDelete);
  }
}
