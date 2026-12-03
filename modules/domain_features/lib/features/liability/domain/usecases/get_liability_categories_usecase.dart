import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/domain/entities/liability_entity.dart';
import 'package:domain_features/features/category/export_category.dart';
import 'package:injectable/injectable.dart';
import 'package:multiple_result/multiple_result.dart';

/// The enabled loan types a liability of one direction can have, in the
/// order they are offered: the seed order, with "other" types last.
@lazySingleton
class GetLiabilityCategoriesUseCase {
  GetLiabilityCategoriesUseCase(this._getCategories);

  final GetCategoriesUseCase _getCategories;

  /// [direction] is a [LiabilityDirection] value.
  Future<Result<List<CategoryEntity>, CcFailure>> call(String direction) async {
    final result = await _getCategories.call();
    return result.when((categories) {
      final groupId = direction == LiabilityDirection.borrow
          ? CategorySeed.liabilityBorrowGroupId
          : CategorySeed.debtLoanLendGroupId;

      final filtered = categories
          .where(
            (c) =>
                c.type == CategoryType.liability &&
                c.hasEnabled &&
                c.groupId == groupId,
          )
          .toList();

      final seedIndexMap = <String, int>{};
      for (int i = 0; i < CategorySeed.categories.length; i++) {
        seedIndexMap[CategorySeed.categories[i].id] = i;
      }

      filtered.sort((a, b) {
        final hasOtherA = a.nameKey.contains('other');
        final hasOtherB = b.nameKey.contains('other');
        if (hasOtherA && !hasOtherB) return 1;
        if (!hasOtherA && hasOtherB) return -1;
        final indexA = seedIndexMap[a.id] ?? 999;
        final indexB = seedIndexMap[b.id] ?? 999;
        return indexA.compareTo(indexB);
      });

      return Success<List<CategoryEntity>, CcFailure>(filtered);
    }, Error<List<CategoryEntity>, CcFailure>.new);
  }
}
