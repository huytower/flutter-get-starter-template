import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:domain_features/features/category/export_category.dart';
import 'package:flutter/material.dart';

import '../../../../core/quick_entry/quick_entry_parser_helper.dart';
import '../widgets/smart_entry_preview_sheet.dart';
import 'quick_entry_session.dart';
import 'smart_entry_preview_state.dart';

/// Where a quick entry's result goes once it is read (typed, dictated or
/// scanned): one entry the form can take as it is fills the form, so only
/// its submit is left; anything unclear opens the preview sheet, where the
/// user settles it and confirms ([QuickEntrySession.commitQuickEntryRows]:
/// saved directly on the expense/income tabs, into the form elsewhere).
/// Owned by a [QuickEntrySession].
class QuickEntryResultDelivery {
  QuickEntryResultDelivery(this._session);

  final QuickEntrySession _session;

  Future<void> deliver(
    BuildContext context,
    List<ParsedTransactionEntity> rows,
  ) async {
    // The user may have changed their categories since the form opened.
    await _session.refreshQuickEntryCategories();
    if (!context.mounted || _session.hasQuickEntryDisposed) return;
    if (rows.length == 1 && hasClearRow(rows.single)) {
      '[AI_PARSING] ✍️ Clear result | filling the form'.Log(
        'QuickEntryResultDelivery',
      );
      _session.applyQuickEntryParse(rows.single);
      return;
    }
    '[AI_PARSING] 🔎 Unclear result | rows=${rows.length} | opening preview'
        .Log('QuickEntryResultDelivery');
    await presentPreview(context, rows);
  }

  /// Whether [row] fills the form with nothing left to guess: an amount, a
  /// type the form records, and a category the user keeps for this form
  /// (enabled in category settings; for asset forms, one of their records).
  bool hasClearRow(ParsedTransactionEntity row) =>
      (row.amount ?? 0) > 0 &&
      (row.type == null || row.type == _session.host.quickEntryCategoryType) &&
      !_session.hasCategoryMissingFor(row);

  Future<void> presentPreview(
    BuildContext context,
    List<ParsedTransactionEntity> rows,
  ) async {
    final host = _session.host;
    final types = _session.quickEntryCloudCategoryTypes;
    final groupIds = host.quickEntryCategoryGroupIds;
    final categories =
        (await _session.handler.parser.loadCategories()).tryGetSuccess() ??
        const <CategoryEntity>[];
    if (!context.mounted || _session.hasQuickEntryDisposed) return;

    final state = SmartEntryPreviewState(
      parsed: rows,
      categories: [
        for (final category in categories)
          if (category.hasEnabled &&
              types.contains(category.type) &&
              (groupIds == null || groupIds.contains(category.groupId)))
            category,
      ],
      wallets: host.wallets.toList(),
      config: SmartEntryPreviewConfig(
        types: types,
        currencyCode: host.currencyCode.value,
        showCategory: host.quickEntryShowsCategoryInLabel,
        appliesToForm: !_session.quickEntryCommitsDirectly,
      ),
      defaultWalletId: host.selectedWalletId.value ?? '',
    );
    final committed = await SmartEntryPreviewSheet.show(
      context,
      state: state,
      onConfirm: (edited) => _session.commitQuickEntryRows(context, edited),
    );
    if (committed == true && !_session.hasQuickEntryDisposed) {
      _session.quickEntryController.clear();
    }
  }
}
