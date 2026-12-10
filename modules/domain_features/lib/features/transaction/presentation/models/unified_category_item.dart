import 'package:equatable/equatable.dart';

class UnifiedCategoryItem extends Equatable {
  final String id;
  final String? budgetId;
  final String categoryId;

  /// The localization key for the category name. If present, the UI will
  /// translate this key into the current language.
  final String? nameKey;

  /// A specific name provided by the user (for customized budgets). If
  /// present, this name will be shown as-is without translation.
  final String? customName;

  /// Name key of the underlying category when [nameKey] is not set (a budget
  /// with its own name).
  final String? categoryNameKey;

  final int iconCode;
  final String? iconFamily;
  final DateTime lastActivityAt;
  final bool hasBudget;

  /// The original order from the seed data, used as a secondary sort key
  /// when [lastActivityAt] is identical (e.g., first launch).
  final int initialOrder;

  const UnifiedCategoryItem({
    required this.id,
    this.budgetId,
    required this.categoryId,
    this.nameKey,
    this.customName,
    this.categoryNameKey,
    required this.iconCode,
    this.iconFamily,
    required this.lastActivityAt,
    this.hasBudget = false,
    this.initialOrder = 999,
  });

  @override
  List<Object?> get props => [
    id,
    budgetId,
    categoryId,
    nameKey,
    customName,
    categoryNameKey,
    iconCode,
    iconFamily,
    lastActivityAt,
    hasBudget,
    initialOrder,
  ];
}
