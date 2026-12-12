import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

import 'auth_two_column_body.dart';

class PhoneAuthGradientContainer extends StatelessWidget {
  const PhoneAuthGradientContainer({
    super.key,
    required this.child,
    this.padding,
  });

  final Widget child;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    // On a flip phone cover the gradient runs under the status column; the
    // card keeps clear of it through its own padding.
    final coverEnd = CcSideSafeArea.coverEndInsetOf(context);
    final base =
        padding ??
        EdgeInsets.symmetric(
          horizontal: context.respPadding(CcPaddingParams.PAGE_LG),
          vertical: context.respPadding(CcPaddingParams.PAGE_LG),
        );
    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? Theme.of(context).scaffoldBackgroundColor
          : context.ccColorScheme.surface,
      body: SafeArea(
        right: coverEnd == 0,
        child: CcGradientCardLayout(
          padding: base.copyWith(right: base.right + coverEnd),
          // Wider card when the body is laid out in two columns.
          maxWidth: AuthTwoColumnBody.cardMaxWidth(context),
          child: child,
        ),
      ),
    );
  }
}
