// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:async' as _i687;

import 'package:cc_bridge/export_cc_bridge.dart' as _i727;
import 'package:cc_micro_features/core/di/di.dart' as _i407;
import 'package:cc_micro_features/features/app_update/data/repositories/app_update_repository_impl.dart'
    as _i71;
import 'package:cc_micro_features/features/app_update/domain/repositories/app_update_config_repository.dart'
    as _i413;
import 'package:cc_micro_features/features/app_update/domain/repositories/app_update_repository.dart'
    as _i121;
import 'package:cc_micro_features/features/app_update/domain/usecases/check_app_update_usecase.dart'
    as _i1067;
import 'package:cc_micro_features/features/app_update/domain/usecases/open_app_store_usecase.dart'
    as _i911;
import 'package:cc_micro_features/features/app_update/presentation/app_update_prompter.dart'
    as _i331;
import 'package:cc_micro_features/features/auth/data/datasources/auth_preference_datasource.dart'
    as _i951;
import 'package:cc_micro_features/features/auth/data/repositories/firebase_auth_repository_impl.dart'
    as _i832;
import 'package:cc_micro_features/features/auth/data/services/account_deletion.dart'
    as _i225;
import 'package:cc_micro_features/features/auth/data/services/apple_credential_provider.dart'
    as _i220;
import 'package:cc_micro_features/features/auth/data/services/apple_name_applier.dart'
    as _i180;
import 'package:cc_micro_features/features/auth/data/services/apple_sign_in.dart'
    as _i246;
import 'package:cc_micro_features/features/auth/data/services/deletion_reauthenticator.dart'
    as _i706;
import 'package:cc_micro_features/features/auth/data/services/firebase_credential_auth.dart'
    as _i107;
import 'package:cc_micro_features/features/auth/data/services/google_credential_provider.dart'
    as _i268;
import 'package:cc_micro_features/features/auth/data/services/pending_apple_name_store.dart'
    as _i208;
import 'package:cc_micro_features/features/auth/domain/repositories/auth_repository.dart'
    as _i846;
import 'package:cc_micro_features/features/auth/domain/usecases/auth_state_changes_usecase.dart'
    as _i684;
import 'package:cc_micro_features/features/auth/domain/usecases/delete_account_usecase.dart'
    as _i308;
import 'package:cc_micro_features/features/auth/domain/usecases/get_current_user_usecase.dart'
    as _i380;
import 'package:cc_micro_features/features/auth/domain/usecases/link_with_apple_usecase.dart'
    as _i370;
import 'package:cc_micro_features/features/auth/domain/usecases/link_with_google_usecase.dart'
    as _i1032;
import 'package:cc_micro_features/features/auth/domain/usecases/login_anonymously_usecase.dart'
    as _i566;
import 'package:cc_micro_features/features/auth/domain/usecases/login_usecase.dart'
    as _i23;
import 'package:cc_micro_features/features/auth/domain/usecases/login_with_apple_usecase.dart'
    as _i632;
import 'package:cc_micro_features/features/auth/domain/usecases/login_with_google_usecase.dart'
    as _i811;
import 'package:cc_micro_features/features/auth/domain/usecases/logout_usecase.dart'
    as _i732;
import 'package:cc_micro_features/features/auth/domain/usecases/sign_in_with_phone_number_usecase.dart'
    as _i189;
import 'package:cc_micro_features/features/auth/domain/usecases/verify_phone_number_usecase.dart'
    as _i120;
import 'package:cc_micro_features/features/auth/presentation/bloc/login_bloc.dart'
    as _i345;
import 'package:cc_micro_features/features/auth/presentation/bloc/phone_auth_bloc.dart'
    as _i902;
import 'package:cc_micro_features/features/auth/presentation/bloc/social_sign_in.dart'
    as _i1022;
import 'package:cc_micro_features/features/auth/presentation/session/session_provider_impl.dart'
    as _i638;
import 'package:cc_micro_features/features/biometric/data/datasources/biometric_local_data_source.dart'
    as _i350;
import 'package:cc_micro_features/features/biometric/data/repositories/biometric_repository_impl.dart'
    as _i32;
import 'package:cc_micro_features/features/biometric/domain/repositories/biometric_repository.dart'
    as _i521;
import 'package:cc_micro_features/features/biometric/domain/usecases/authenticate_with_biometrics_usecase.dart'
    as _i721;
import 'package:cc_micro_features/features/biometric/presentation/bloc/biometric_bloc.dart'
    as _i384;
import 'package:cc_micro_features/features/messaging/data/services/firebase_messaging_service_impl.dart'
    as _i441;
import 'package:cc_micro_features/features/web/presentation/cubit/web_cubit.dart'
    as _i354;
import 'package:cc_sdk/export_cc_sdk.dart' as _i54;
import 'package:cc_sdk_data/export_cc_sdk_data.dart' as _i436;
import 'package:firebase_auth/firebase_auth.dart' as _i59;
import 'package:firebase_messaging/firebase_messaging.dart' as _i892;
import 'package:google_sign_in/google_sign_in.dart' as _i116;
import 'package:injectable/injectable.dart' as _i526;

class CcMicroFeaturesPackageModule extends _i526.MicroPackageModule {
// initializes the registration of main-scope dependencies inside of GetIt
  @override
  _i687.FutureOr<void> init(_i526.GetItHelper gh) {
    final messagingModule = _$MessagingModule();
    gh.factory<_i354.WebCubit>(() => _i354.WebCubit());
    gh.lazySingleton<_i892.FirebaseMessaging>(
        () => messagingModule.firebaseMessaging);
    gh.lazySingleton<_i951.AuthPreferenceDataSource>(
        () => _i951.AuthPreferenceDataSource());
    gh.lazySingleton<_i208.PendingAppleNameStore>(
        () => _i208.PendingAppleNameStore());
    gh.lazySingleton<_i350.BiometricLocalDataSource>(
        () => _i350.BiometricLocalDataSource());
    gh.lazySingleton<_i268.GoogleCredentialProvider>(
        () => _i268.GoogleCredentialProvider(gh<_i116.GoogleSignIn>()));
    gh.lazySingleton<_i121.AppUpdateRepository>(
        () => _i71.AppUpdateRepositoryImpl());
    gh.lazySingleton<_i220.AppleCredentialProvider>(
        () => _i220.AppleCredentialProvider(gh<_i208.PendingAppleNameStore>()));
    gh.lazySingleton<_i521.BiometricRepository>(() =>
        _i32.BiometricRepositoryImpl(gh<_i350.BiometricLocalDataSource>()));
    gh.lazySingleton<_i107.FirebaseCredentialAuth>(
        () => _i107.FirebaseCredentialAuth(gh<_i59.FirebaseAuth>()));
    gh.lazySingleton<_i436.CcMessagingService>(() =>
        _i441.FirebaseMessagingServiceImpl(gh<_i892.FirebaseMessaging>()));
    gh.lazySingleton<_i180.AppleNameApplier>(() => _i180.AppleNameApplier(
          gh<_i59.FirebaseAuth>(),
          gh<_i208.PendingAppleNameStore>(),
          gh<_i220.AppleCredentialProvider>(),
        ));
    gh.lazySingleton<_i246.AppleSignIn>(() => _i246.AppleSignIn(
          gh<_i220.AppleCredentialProvider>(),
          gh<_i107.FirebaseCredentialAuth>(),
          gh<_i180.AppleNameApplier>(),
        ));
    gh.lazySingleton<_i1067.CheckAppUpdateUseCase>(
        () => _i1067.CheckAppUpdateUseCase(
              gh<_i413.AppUpdateConfigRepository>(),
              gh<_i121.AppUpdateRepository>(),
            ));
    gh.lazySingleton<_i911.OpenAppStoreUseCase>(() => _i911.OpenAppStoreUseCase(
          gh<_i413.AppUpdateConfigRepository>(),
          gh<_i121.AppUpdateRepository>(),
        ));
    gh.lazySingleton<_i331.AppUpdatePrompter>(
        () => _i331.AppUpdatePrompter(gh<_i1067.CheckAppUpdateUseCase>()));
    gh.lazySingleton<_i706.DeletionReauthenticator>(
        () => _i706.DeletionReauthenticator(
              gh<_i59.FirebaseAuth>(),
              gh<_i268.GoogleCredentialProvider>(),
              gh<_i220.AppleCredentialProvider>(),
            ));
    gh.lazySingleton<_i721.AuthenticateWithBiometricsUseCase>(() =>
        _i721.AuthenticateWithBiometricsUseCase(
            gh<_i521.BiometricRepository>()));
    gh.lazySingleton<_i225.AccountDeletion>(() => _i225.AccountDeletion(
          gh<_i59.FirebaseAuth>(),
          gh<_i706.DeletionReauthenticator>(),
        ));
    gh.factory<_i384.BiometricBloc>(() => _i384.BiometricBloc(
          gh<_i721.AuthenticateWithBiometricsUseCase>(),
          gh<_i521.BiometricRepository>(),
        ));
    gh.lazySingleton<_i846.AuthRepository>(
        () => _i832.FirebaseAuthRepositoryImpl(
              gh<_i59.FirebaseAuth>(),
              gh<_i268.GoogleCredentialProvider>(),
              gh<_i107.FirebaseCredentialAuth>(),
              gh<_i246.AppleSignIn>(),
              gh<_i225.AccountDeletion>(),
            ));
    gh.lazySingleton<_i684.AuthStateChangesUseCase>(
        () => _i684.AuthStateChangesUseCase(gh<_i846.AuthRepository>()));
    gh.lazySingleton<_i308.DeleteAccountUseCase>(
        () => _i308.DeleteAccountUseCase(gh<_i846.AuthRepository>()));
    gh.lazySingleton<_i380.GetCurrentUserUseCase>(
        () => _i380.GetCurrentUserUseCase(gh<_i846.AuthRepository>()));
    gh.lazySingleton<_i370.LinkWithAppleUseCase>(
        () => _i370.LinkWithAppleUseCase(gh<_i846.AuthRepository>()));
    gh.lazySingleton<_i1032.LinkWithGoogleUseCase>(
        () => _i1032.LinkWithGoogleUseCase(gh<_i846.AuthRepository>()));
    gh.lazySingleton<_i566.LoginAnonymouslyUseCase>(
        () => _i566.LoginAnonymouslyUseCase(gh<_i846.AuthRepository>()));
    gh.lazySingleton<_i23.LoginUseCase>(
        () => _i23.LoginUseCase(gh<_i846.AuthRepository>()));
    gh.lazySingleton<_i632.LoginWithAppleUseCase>(
        () => _i632.LoginWithAppleUseCase(gh<_i846.AuthRepository>()));
    gh.lazySingleton<_i811.LoginWithGoogleUseCase>(
        () => _i811.LoginWithGoogleUseCase(gh<_i846.AuthRepository>()));
    gh.lazySingleton<_i732.LogoutUseCase>(
        () => _i732.LogoutUseCase(gh<_i846.AuthRepository>()));
    gh.lazySingleton<_i189.SignInWithPhoneNumberUseCase>(
        () => _i189.SignInWithPhoneNumberUseCase(gh<_i846.AuthRepository>()));
    gh.lazySingleton<_i120.VerifyPhoneNumberUseCase>(
        () => _i120.VerifyPhoneNumberUseCase(gh<_i846.AuthRepository>()));
    gh.factory<_i902.PhoneAuthBloc>(() => _i902.PhoneAuthBloc(
          gh<_i120.VerifyPhoneNumberUseCase>(),
          gh<_i189.SignInWithPhoneNumberUseCase>(),
        ));
    gh.lazySingleton<_i727.SessionContract>(() => _i638.SessionProviderImpl(
          gh<_i380.GetCurrentUserUseCase>(),
          gh<_i684.AuthStateChangesUseCase>(),
          gh<_i732.LogoutUseCase>(),
        ));
    gh.factory<_i1022.SocialSignIn>(() => _i1022.SocialSignIn(
          gh<_i811.LoginWithGoogleUseCase>(),
          gh<_i1032.LinkWithGoogleUseCase>(),
          gh<_i632.LoginWithAppleUseCase>(),
          gh<_i370.LinkWithAppleUseCase>(),
        ));
    gh.factory<_i345.LoginBloc>(() => _i345.LoginBloc(
          gh<_i23.LoginUseCase>(),
          gh<_i1022.SocialSignIn>(),
          gh<_i951.AuthPreferenceDataSource>(),
          gh<_i54.CcAnalytics>(),
        ));
  }
}

class _$MessagingModule extends _i407.MessagingModule {}
