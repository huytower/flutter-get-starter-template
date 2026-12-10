import 'package:catcher_2/catcher_2.dart';
import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:injectable/injectable.dart';
import 'package:multiple_result/multiple_result.dart';

import 'apple_credential_provider.dart';
import 'apple_name_applier.dart';
import 'firebase_credential_auth.dart';

/// Signing in with, or linking, an Apple account: the Apple sheet, the Firebase
/// credential, then saving the name Apple sent.
@lazySingleton
class AppleSignIn {
  AppleSignIn(this._apple, this._auth, this._appleName);

  final AppleCredentialProvider _apple;
  final FirebaseCredentialAuth _auth;
  final AppleNameApplier _appleName;

  static const String _tag = 'FirebaseAuthRepositoryImpl';

  Future<Result<CcUserEntity, CcFailure>> signIn() async {
    'signInWithApple started'.Log(_tag);
    final credResult = await _apple.getCredential();

    return credResult.when(
      (apple) async {
        'Apple credential acquired successfully, signing in with Firebase credential'
            .Log(_tag);
        final signInResult = await _auth.signIn(apple.credential);
        if (signInResult.isError()) {
          final failure = signInResult.tryGetError()!;
          'signInWithCredential error: ${failure.message}'.Log(_tag);
          Catcher2.reportCheckedError(
            Exception('Apple Sign-In Firebase Auth error: ${failure.message}'),
            StackTrace.current,
          );
          return signInResult;
        }
        return _appleName.apply(
          signInResult.tryGetSuccess()!,
          apple.fullName,
          flow: 'signIn',
          isNewUser: _auth.lastIsNewUser,
        );
      },
      (failure) {
        'signInWithApple failed at credential stage: ${failure.message}'.Log(
          _tag,
        );
        return Error(failure);
      },
    );
  }

  Future<Result<CcUserEntity, CcFailure>> link() async {
    final credResult = await _apple.getCredential();

    return credResult.when((apple) async {
      final linked = await _auth.link(apple.credential);
      if (linked.isError()) return linked;
      return _appleName.apply(
        linked.tryGetSuccess()!,
        apple.fullName,
        flow: 'link',
        isNewUser: _auth.lastIsNewUser,
      );
    }, (failure) => Error(failure));
  }
}
