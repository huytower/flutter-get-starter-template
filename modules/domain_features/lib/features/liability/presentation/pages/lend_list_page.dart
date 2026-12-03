import 'package:auto_route/auto_route.dart';
import 'package:domain_features/core/domain/entities/liability_entity.dart';
import 'package:flutter/material.dart';

import '../widgets/liability_balance_list_view.dart';

/// The lending (Cho mượn) list; see [LiabilityBalanceListView].
@RoutePage()
class LendListPage extends StatelessWidget {
  const LendListPage({super.key, this.openAddOnStart = false});

  /// Opens the "add lend" sheet as soon as the page is shown (e.g. when
  /// coming from the Lend form's customize cell).
  final bool openAddOnStart;

  /// Pushes the page, optionally with the "add lend" sheet open.
  static Future<void> open(BuildContext context, {bool openAdd = false}) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LendListPage(openAddOnStart: openAdd),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LiabilityBalanceListView(
      direction: LiabilityDirection.lend,
      openAddOnStart: openAddOnStart,
    );
  }
}
