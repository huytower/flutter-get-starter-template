import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../get_x/reconciliation_controller.dart';
import 'reconciliation_success_sheet.dart';

class ReconciliationConfirmButton extends StatelessWidget {
  const ReconciliationConfirmButton({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ReconciliationController>();
    final scheme = context.ccColorScheme;
    final hasDark = scheme.brightness == Brightness.dark;
    // The dark theme's primaryContainer would sink into the card.
    final fill = hasDark ? scheme.primary : scheme.primaryContainer;
    return Obx(() {
      final busy = controller.hasSubmitting.value;
      final hasEnabled = controller.canReconcile;

      // Sits on the dark floating card: a light mint button when it can be
      // pressed, a muted one while a wallet is still unmatched.
      return CcSubmitButton(
        text: el.tr(PrjLocaleKeys.reconciliation_confirm),
        hasSubmitting: busy,
        hasEnabled: hasEnabled,
        onTap: () => _confirm(context, controller),
        activeColor: scheme.onPrimary.withValues(alpha: 0.18),
        widthFactor: 0.6,
        height: context.respDim(44),
        textStyle: context.ccTextTheme.titleSmall?.copyWith(
          fontWeight: CcTypographyParams.bold,
        ),
        leadingIcon: hasEnabled ? Icons.handshake_outlined : Icons.lock_outline,
        leadingIconSize: 18,
        gradient: LinearGradient(colors: [fill, fill]),
        gradientForegroundColor: hasDark
            ? scheme.onPrimary
            : scheme.onPrimaryContainer,
      );
    });
  }

  Future<void> _confirm(
    BuildContext context,
    ReconciliationController controller,
  ) async {
    // Confirming closes the cycle, which takes this button off the page, so
    // the sheets and the page pop go through the navigator.
    final navigator = Navigator.of(context);
    final error = await controller.performReconciliation();
    if (!navigator.mounted) return;
    if (error != null) {
      CcSnackBarHelper.showErrorSnackBar(
        context: navigator.context,
        message: error,
      );
      return;
    }
    await showDialog<void>(
      context: navigator.context,
      barrierDismissible: false,
      builder: (_) => ReconciliationSuccessSheet(onDismiss: navigator.pop),
    );
  }
}
