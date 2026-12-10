import '../../../wallet/domain/entities/wallet_balance_entity.dart';
import 'reconciliation_controller.dart';

/// What the user has counted so far, for the summary on the reconcile screen.
extension ReconciliationCountedSummary on ReconciliationController {
  // What the user has actually entered. [systemTotal] / [actualTotal] above
  // treat an uncounted wallet as matching (that is how it is recorded), so the
  // screen reads these instead: nothing typed means nothing counted, matched
  // or summed.
  Iterable<WalletBalanceEntity> get _counted =>
      balances.where((b) => actualOf(b.wallet.id) != null);

  /// Wallets the user has entered an amount for.
  int get countedCount => _counted.length;

  /// Counted wallets whose amount equals the book balance or whose
  /// difference was acknowledged.
  int get matchedCount => _counted
      .where(
        (b) =>
            actualOf(b.wallet.id) == b.bookBalance ||
            hasAcknowledged(b.wallet.id),
      )
      .length;

  int get countedBookTotal => _counted.fold(0, (sum, b) => sum + b.bookBalance);

  int get countedActualTotal =>
      _counted.fold(0, (sum, b) => sum + actualOf(b.wallet.id)!);
}
