import 'package:cc_micro_features/features/auth/domain/auth_failures.dart';
import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:injectable/injectable.dart';
import 'package:multiple_result/multiple_result.dart';

/// Runs the Google Sign-In sheet and returns a Firebase credential.
@lazySingleton
class GoogleCredentialProvider {
  GoogleCredentialProvider(this._googleSignIn);

  final GoogleSignIn _googleSignIn;

  /// Email of the Google account picked in the last Google sheet, so account
  /// deletion can tell whether the user confirmed with the right account.
  String? lastEmail;

  Future<Result<firebase_auth.AuthCredential, CcFailure>>
  getCredential() async {
    lastEmail = null;
    try {
      await _googleSignIn.initialize();
      final googleUser = await _googleSignIn.authenticate();
      lastEmail = googleUser.email;
      final googleAuth = googleUser.authentication;

      return Success(
        firebase_auth.GoogleAuthProvider.credential(
          idToken: googleAuth.idToken,
        ),
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return const Error(AuthCancelledFailure());
      }
      return Error(CcServerFailure(e.toString()));
    } catch (_) {
      return const Error(
        CcUnknownFailure('An error occurred during Google authentication'),
      );
    }
  }

  Future<void> signOut() => _googleSignIn.signOut();
}
