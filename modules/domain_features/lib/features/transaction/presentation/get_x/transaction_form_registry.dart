import 'package:get/get.dart';
import '../../../../core/quick_entry/quick_entry_intent.dart';
import '../../../liability/presentation/get_x/borrow_form_controller.dart';
import '../../../liability/presentation/get_x/lend_form_controller.dart';
import 'expense_form_controller.dart';
import 'income_form_controller.dart';
import 'investment_form_controller.dart';
import 'transaction_form_controller.dart';
import 'transaction_tab_kind.dart';

/// Finds the form controller behind a transaction tab or quick-entry intent.
class TransactionFormRegistry {
  const TransactionFormRegistry._();

  static TransactionTabKind tabForIntent(QuickEntryIntent intent) =>
      switch (intent) {
        QuickEntryIntent.expense => TransactionTabKind.expense,
        QuickEntryIntent.income => TransactionTabKind.income,
        QuickEntryIntent.investment => TransactionTabKind.investment,
        QuickEntryIntent.debt => TransactionTabKind.borrow,
        QuickEntryIntent.lend => TransactionTabKind.lend,
      };

  /// The form controller behind [tab], or null when it is not registered.
  /// With [onlyIfBuilt], also null while it is registered but not built yet:
  /// the controllers are registered lazily so startup stays light, and asking
  /// for one that was never shown would build it just to refresh it.
  static TransactionFormController? of(
    TransactionTabKind tab, {
    bool onlyIfBuilt = false,
  }) => switch (tab) {
    TransactionTabKind.expense => _formController<ExpenseFormController>(
      onlyIfBuilt,
    ),
    TransactionTabKind.income => _formController<IncomeFormController>(
      onlyIfBuilt,
    ),
    TransactionTabKind.investment => _formController<InvestmentFormController>(
      onlyIfBuilt,
    ),
    TransactionTabKind.borrow => _formController<BorrowFormController>(
      onlyIfBuilt,
    ),
    TransactionTabKind.lend => _formController<LendFormController>(onlyIfBuilt),
  };

  static T? _formController<T extends TransactionFormController>(
    bool onlyIfBuilt,
  ) {
    if (!Get.isRegistered<T>()) return null;
    if (onlyIfBuilt && Get.isPrepared<T>()) return null;
    return Get.find<T>();
  }
}
