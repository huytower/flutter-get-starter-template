import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:injectable/injectable.dart';
import 'package:multiple_result/multiple_result.dart';

import '../../domain/usecases/link_with_apple_usecase.dart';
import '../../domain/usecases/link_with_google_usecase.dart';
import '../../domain/usecases/login_with_apple_usecase.dart';
import '../../domain/usecases/login_with_google_usecase.dart';

/// The four social sign-in actions the login screen offers: sign in with, or
/// link to the current account, Google and Apple.
@injectable
class SocialSignIn {
  SocialSignIn(
    this._loginWithGoogle,
    this._linkWithGoogle,
    this._loginWithApple,
    this._linkWithApple,
  );

  final LoginWithGoogleUseCase _loginWithGoogle;
  final LinkWithGoogleUseCase _linkWithGoogle;
  final LoginWithAppleUseCase _loginWithApple;
  final LinkWithAppleUseCase _linkWithApple;

  Future<Result<CcUserEntity, CcFailure>> loginWithGoogle() =>
      _loginWithGoogle.call();

  Future<Result<CcUserEntity, CcFailure>> linkWithGoogle() =>
      _linkWithGoogle.call();

  Future<Result<CcUserEntity, CcFailure>> loginWithApple() =>
      _loginWithApple.call();

  Future<Result<CcUserEntity, CcFailure>> linkWithApple() =>
      _linkWithApple.call();
}
