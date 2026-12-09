import 'reconciliation_controller.dart';

/// The keypad editing of one wallet's counted amount: which wallet is being
/// edited, and the digits typed so far.
extension ReconciliationAmountInput on ReconciliationController {
  void startEditing(String walletId) {
    editingWalletId.value = walletId;
    amountStr.value = (actualOf(walletId) ?? 0).toString();
  }

  void stopEditing() {
    editingWalletId.value = null;
  }

  void updateAmount(String key) {
    if (amountStr.value == '0') {
      if (key != '0' && key != '000') {
        amountStr.value = key;
      }
    } else {
      amountStr.value += key;
    }
    _syncActual();
  }

  void deleteChar() {
    if (amountStr.value.length > 1) {
      amountStr.value = amountStr.value.substring(
        0,
        amountStr.value.length - 1,
      );
    } else {
      amountStr.value = '0';
    }
    _syncActual();
  }

  void clearAmount() {
    amountStr.value = '0';
    _syncActual();
  }

  void setAmount(int value) {
    amountStr.value = value.toString();
    _syncActual();
  }

  void _syncActual() {
    if (editingWalletId.value != null) {
      setActual(editingWalletId.value!, int.tryParse(amountStr.value) ?? 0);
    }
  }
}
