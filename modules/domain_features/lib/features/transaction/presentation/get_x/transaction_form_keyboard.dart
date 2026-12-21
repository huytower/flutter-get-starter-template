part of 'transaction_form_controller.dart';

extension _TransactionFormKeyboard on TransactionFormController {
  void _performHandleKeyPress(String key) {
    if (amountStr.value == '0') {
      if (key != '0' && key != '000') {
        amountStr.value = key;
      }
    } else {
      amountStr.value += key;
    }
  }

  void _performHandleDelete() {
    if (amountStr.value.length > 1) {
      amountStr.value = amountStr.value.substring(
        0,
        amountStr.value.length - 1,
      );
    } else {
      amountStr.value = '0';
    }
  }

  Future<void> _performPickDate(BuildContext context) async {
    final picked = await TransactionFormHelpers.pickDate(
      context,
      date.value,
      hasFutureDates: true,
    );
    if (picked == null) return;
    _hasChosenDate = true;
    date.value = TransactionFormHelpers.updateDatePreserveTime(
      date.value,
      picked,
    );
  }
}
