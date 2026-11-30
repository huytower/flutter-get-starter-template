import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/presentation/widgets/ticket/ticket_titled_content.dart';
import '../../../wallet/presentation/widgets/wallet_strip_card.dart';
import '../get_x/transaction_form_controller.dart';

/// A wallet picker bound to [controller]'s wallets and selection, titled by a
/// ticket. The form supplies the [label] (it differs per form and direction)
/// and, for a non-default look, [background].
class FormWalletSection extends StatelessWidget {
  const FormWalletSection({
    super.key,
    required this.controller,
    required this.label,
    required this.activeColor,
    this.background,
  });

  final TransactionFormController controller;
  final String label;
  final Color activeColor;
  final LinearGradient? background;

  @override
  Widget build(BuildContext context) {
    return TicketTitledContent(
      title: label,
      // Tucks the ticket at the edge of the form card around this section.
      endOutset: context.respPadding(CcPaddingParams.SPACE_MD),
      child: Obx(
        () => WalletStripCard(
          wallets: controller.wallets.toList(),
          selectedWalletId: controller.selectedWalletId.value,
          activeColor: activeColor,
          defaultBackgroundColor:
              background ?? context.verticalGradient(activeColor),
          onWalletSelected: controller.setWalletId,
        ),
      ),
    );
  }
}
