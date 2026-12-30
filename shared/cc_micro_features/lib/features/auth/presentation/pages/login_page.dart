import 'package:auto_route/auto_route.dart';
import 'package:cc_bridge/export_cc_bridge.dart' hide getIt;
import 'package:cc_micro_features/l10n/cc_mf_locale_keys.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/di.dart';
import '../bloc/login_bloc.dart';
import '../bloc/login_state.dart';
import 'widgets/auth_two_column_body.dart';
import 'widgets/login_card_content.dart';

@RoutePage()
class LoginPage extends StatelessWidget {
  const LoginPage({super.key, this.showGradient = true});

  final bool showGradient;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => getIt<LoginBloc>(),
      child: _LoginView(showGradient: showGradient),
    );
  }
}

class _LoginView extends StatefulWidget {
  const _LoginView({this.showGradient = true});

  final bool showGradient;

  @override
  State<_LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<_LoginView> {
  bool get _hasLinking => FirebaseAuth.instance.currentUser != null;

  @override
  Widget build(BuildContext context) {
    return BlocListener<LoginBloc, LoginState>(
      listener: (context, state) {
        if (state is LoginSuccess) {
          getIt<AuthCoordinator>().navigateToDashboard(context);
        } else if (state is LoginLoading) {
          CcDialogHelper.showLoadingBottomSheet(context);
        } else if (state is LoginCancelled) {
          // User dismissed the Google/Apple sheet: just close the loading
          // sheet, no error.
          Navigator.of(context, rootNavigator: true).popUntil(
            (route) => route.isFirst || route is! ModalBottomSheetRoute,
          );
        } else if (state is LoginError) {
          // Dismiss the loading bottom sheet if it's on top
          Navigator.of(context, rootNavigator: true).popUntil(
            (route) => route.isFirst || route is! ModalBottomSheetRoute,
          );
          CcDialogHelper.showMessageBottomSheet(
            context: context,
            content: state.message,
            hasOnlyConfirm: true,
          );
        }
      },
      child: Scaffold(
        // Paint the whole route, including insets, throughout push/pop.
        backgroundColor: context.ccColorScheme.surface,
        appBar: CcGradientAppBar.create(
          context,
          title: const SizedBox.shrink(),
          leading: CcIconButton.bouncing(
            icon: CcPackIcon(
              Icons.arrow_back_ios_rounded,
              color: context.ccColorScheme.onPrimary,
              size: context.respIconSize(baseSize: 24),
            ),
            onTap: () => Navigator.of(context).pop(),
          ),
        ),
        body: SafeArea(
          bottom: false,
          child: BlocBuilder<LoginBloc, LoginState>(
            builder: (context, state) {
              return CcGradientCardLayout(
                padding: EdgeInsets.fromLTRB(
                  context.respPadding(CcPaddingParams.PAGE_LG),
                  context.respPadding(CcPaddingParams.PAGE_LG),
                  context.respPadding(CcPaddingParams.PAGE_LG),
                  context.respPadding(CcPaddingParams.PAGE_LG) +
                      MediaQuery.paddingOf(context).bottom,
                ),
                maxWidth:
                    AuthTwoColumnBody.cardMaxWidth(context) ??
                    (CcContextExtension(context).hasPortrait
                        ? context.respDim(400)
                        : context.respDim(600)),
                child: LoginCardContent(
                  onPhoneLogin: () =>
                      getIt<AuthCoordinator>().navigateToPhoneAuth(context),
                  loginTitle: _hasLinking
                      ? el.tr(CcMfLocaleKeys.auth_link_account)
                      : el.tr(CcMfLocaleKeys.auth_login),
                  phoneLoginTitle: _hasLinking
                      ? el.tr(CcMfLocaleKeys.auth_link_phone)
                      : el.tr(CcMfLocaleKeys.auth_login_phone),
                  hasLinking: _hasLinking,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
