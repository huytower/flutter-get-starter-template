import 'package:domain_features/features/wallet/domain/entities/wallet_totals.dart';

import 'wallet_controller.dart';

/// Copies the header totals computed by [WalletTotals] into the controller's
/// observable values.
extension WalletTotalsRefresh on WalletController {
  void recalculateTotals() {
    final totals = WalletTotals.of(
      wallets,
      displayBalanceOf: displayBookBalanceOf,
      statsOf: investmentStatsOf,
      monthlyStatsOf: monthlyInvestmentStatsOf,
    );
    totalBalance.value = totals.total;
    liquidBalance.value = totals.liquid;
    investmentBalance.value = totals.allTimeInvested;
    allTimeInvested.value = totals.allTimeInvested;
    allTimeReturned.value = totals.allTimeReturned;
    monthlyInvested.value = totals.monthlyInvested;
    monthlyReturned.value = totals.monthlyReturned;
    investmentRoiPercent.value = totals.roiPercent;
    investmentBreakevenPercent.value = totals.breakevenPercent;
    monthlyRoiPercent.value = totals.monthlyRoiPercent;
    monthlyBreakevenPercent.value = totals.monthlyBreakevenPercent;
    emergencyFundBalance.value = totals.emergencyFund;
    liabilityBalance.value = 0;
  }
}
