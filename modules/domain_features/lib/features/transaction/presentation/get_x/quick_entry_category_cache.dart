import 'package:cc_sdk/export_cc_sdk.dart';

import '../../../../core/domain/entities/category_entity.dart';
import '../../../../core/quick_entry/quick_entry_host.dart';
import '../../domain/entities/parsed_transaction_entity.dart';
import 'quick_entry_parser.dart';

/// The categories a quick entry may resolve to in one form: loads and caches
/// them, and says whether a parsed result's category is usable.
class QuickEntryCategoryCache {
  QuickEntryCategoryCache(this._form, this._parser);

  final QuickEntryHost _form;
  final QuickEntryParser _parser;

  List<CategoryEntity> _categories = [];

  bool get hasEmpty => _categories.isEmpty;

  /// Ids of the cached categories; the default for
  /// [TransactionFormController.quickEntryAvailableCategoryIds].
  List<String> get ids => _categories.map((category) => category.id).toList();

  /// Reloads the cache. Call again whenever the form's
  /// [TransactionFormController.quickEntryCategoryGroupIds] change at runtime
  /// (e.g. Loan switching direction), or labels go stale.
  Future<void> refresh() async {
    final result = await _parser.loadCategories();
    final groupIds = _form.quickEntryCategoryGroupIds;
    _categories =
        result
            .tryGetSuccess()
            ?.where(
              (category) =>
                  category.hasEnabled &&
                  category.type == _form.quickEntryCategoryType &&
                  (groupIds == null || groupIds.contains(category.groupId)),
            )
            .toList() ??
        [];
  }

  CategoryEntity? find(String id) {
    for (final category in _categories) {
      if (category.id == id) return category;
    }
    return null;
  }

  /// Whether [result]'s category is unusable in this form — never resolved,
  /// or resolved to an id this form can't record against.
  bool hasMissingFor(ParsedTransactionEntity result) {
    // Nothing to record against at all, whatever the parse resolved.
    if (!_form.quickEntryHasSelectableCategory) return true;

    final id = result.categoryId;
    if (id == null) return true;

    final availableIds = _form.quickEntryAvailableCategoryIds;
    final hasAvailable = availableIds.contains(id);
    '[AI_PARSING] 🔍 Checking category missing | id=$id | isAvailable=$hasAvailable | availableCount=${availableIds.length}'
        .Log('QuickEntryCategoryCache');
    return !hasAvailable;
  }
}
