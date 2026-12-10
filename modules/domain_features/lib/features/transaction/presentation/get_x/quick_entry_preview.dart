import 'package:domain_features/features/category/export_category.dart';
import 'package:flutter/material.dart';

import '../../../../core/quick_entry/quick_entry_parser_helper.dart';
import '../widgets/smart_entry_preview_sheet.dart';
import 'quick_entry_session.dart';
import 'smart_entry_preview_state.dart';

/// Shows the smart-entry preview sheet for the rows the model returned.
class QuickEntryPreview {
  const QuickEntryPreview._();

  static Future<void> present(
    QuickEntrySession session,
    BuildContext context,
    List<ParsedTransactionEntity> rows,
  ) async {
    session.quickEntrySuggestion.value = null;
    final types = session.quickEntryCloudCategoryTypes;
    final groupIds = session.host.quickEntryCategoryGroupIds;
    final categories =
        (await session.handler.parser.loadCategories()).tryGetSuccess() ??
        const <CategoryEntity>[];
    if (!context.mounted || session.hasQuickEntryDisposed) return;

    final state = SmartEntryPreviewState(
      parsed: rows,
      categories: [
        for (final category in categories)
          if (category.hasEnabled &&
              types.contains(category.type) &&
              (groupIds == null || groupIds.contains(category.groupId)))
            category,
      ],
      wallets: session.host.wallets.toList(),
      config: SmartEntryPreviewConfig(
        types: types,
        currencyCode: session.host.currencyCode.value,
        showCategory: session.host.quickEntryShowsCategoryInLabel,
        appliesToForm: !session.quickEntryCommitsDirectly,
      ),
      defaultWalletId: session.host.selectedWalletId.value ?? '',
    );
    final committed = await SmartEntryPreviewSheet.show(
      context,
      state: state,
      onConfirm: (edited) => session.commitQuickEntryRows(context, edited),
    );
    if (committed == true && !session.hasQuickEntryDisposed) {
      session.quickEntryController.clear();
    }
  }
}
