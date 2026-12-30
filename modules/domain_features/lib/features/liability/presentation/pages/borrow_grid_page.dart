import 'package:auto_route/auto_route.dart';
import 'package:domain_features/core/domain/entities/liability_entity.dart';
import 'package:flutter/material.dart';

import '../widgets/liability_balance_list_view.dart';

/// The borrowing (Vay nợ) list; see [LiabilityBalanceListView].
@RoutePage()
class BorrowGridPage extends StatelessWidget {
  const BorrowGridPage({super.key, this.openAddOnStart = false});

  /// Opens the "add borrow" sheet as soon as the page is shown (e.g. when
  /// coming from the Borrow form's customize cell).
  final bool openAddOnStart;

  /// Pushes the page, optionally with the "add borrow" sheet open.
  static Future<void> open(BuildContext context, {bool openAdd = false}) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BorrowGridPage(openAddOnStart: openAdd),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LiabilityBalanceListView(
      direction: LiabilityDirection.borrow,
      openAddOnStart: openAddOnStart,
    );
  }
}
