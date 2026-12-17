import 'package:easy_localization/easy_localization.dart' as el;

import '../../../../core/domain/entities/wallet_entity.dart';
import '../../../liability/domain/entities/liability_balance_entity.dart';
import 'assistant_catalog.dart';
import 'assistant_operation.dart';

/// Resolves explicit asset names without selecting an arbitrary matching item.
class AssistantAssetFields {
  const AssistantAssetFields(this.text, this.catalog, this.type);
  final String text;
  final AssistantCatalog catalog;
  final String type;

  bool get hasAmbiguousInvestment =>
      catalog.investments
          .where((item) => _matches(catalog.walletLabel(item)))
          .length >
      1;
  bool get hasAmbiguousLiability =>
      catalog.liabilities
          .where(
            (item) =>
                item.liability.hasBorrow == AssistantOperation.isBorrow(type) &&
                _matches(item.liability.categoryLabel),
          )
          .length >
      1;

  WalletEntity? get investment {
    final matches = catalog.investments
        .where((item) => _matches(catalog.walletLabel(item)))
        .toList();
    return matches.length == 1 ? matches.single : null;
  }

  LiabilityBalanceEntity? get liability {
    final matches = catalog.liabilities
        .where(
          (item) =>
              item.liability.hasBorrow == AssistantOperation.isBorrow(type) &&
              _matches(item.liability.categoryLabel),
        )
        .toList();
    return matches.length == 1 ? matches.single : null;
  }

  String? get _explicitName {
    final label = RegExp.escape(el.tr(AssistantOperation.assetLabelKey(type)));
    return RegExp(
      '(?:^|[,;])\\s*$label'
      r'\s*:\s*([^,;]+)',
      caseSensitive: false,
    ).firstMatch(text)?.group(1)?.trim();
  }

  bool get hasUnresolvedExplicitAsset =>
      _explicitName != null &&
      (AssistantOperation.isInvestment(type)
          ? investment == null
          : liability == null);

  bool get hasConflictingLiability =>
      AssistantOperation.isDebt(type) &&
      liability == null &&
      catalog.liabilities.any(
        (item) =>
            item.liability.hasBorrow != AssistantOperation.isBorrow(type) &&
            _matches(item.liability.categoryLabel),
      );

  bool _matches(String name) {
    if (name.trim().isEmpty) return false;
    final explicit = _explicitName;
    if (explicit != null) return explicit.toLowerCase() == name.toLowerCase();
    return RegExp(
      r'(?<![\p{L}\p{N}])' + RegExp.escape(name) + r'(?![\p{L}\p{N}])',
      unicode: true,
      caseSensitive: false,
    ).hasMatch(text);
  }
}
