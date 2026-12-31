import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import '../../../../core/domain/entities/wallet_entity.dart';
import '../../../transaction/domain/usecases/create_wallet_transfer_usecase.dart';
import '../../../wallet/presentation/widgets/transfer_money_sheet.dart';

class FinancialAssistantTransferSheet {
  const FinancialAssistantTransferSheet._();

  static Future<void> show(
    BuildContext context, {
    required List<WalletEntity> wallets,
    required CreateWalletTransferUseCase transfer,
  }) async {
    if (wallets.length < 2) {
      CcSnackBarHelper.showErrorSnackBar(
        context: context,
        message: el.tr(
          PrjLocaleKeys.transaction_validation_transfer_wallets_different,
        ),
      );
      return;
    }
    await TransferMoneySheet.show(
      context,
      sourceWallet: wallets.first,
      transfer: transfer,
    );
  }
}
