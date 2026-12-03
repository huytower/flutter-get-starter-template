import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/domain/entities/liability_entity.dart';
import 'package:injectable/injectable.dart';
import 'package:message/prj_locale_keys.dart';
import 'package:multiple_result/multiple_result.dart';

import '../repositories/liability_repository.dart';

/// Input for [UpdateLiabilityCategoryUseCase].
class UpdateLiabilityCategoryParams {
  const UpdateLiabilityCategoryParams({
    required this.liabilityId,
    required this.categoryId,
    this.categoryIconCode,
    this.categoryIconFamily,
  });

  final String liabilityId;
  final String categoryId;
  final int? categoryIconCode;
  final String? categoryIconFamily;
}

/// Changes the loan type and icon of a stored liability.
///
/// The name ([LiabilityEntity.categoryLabel]) is left alone on purpose: the
/// debt transactions and the deletion find a liability by that name, so
/// renaming it would cut the repayments loose from it. Amounts, dates and the
/// transactions already recorded are not touched either.
@lazySingleton
class UpdateLiabilityCategoryUseCase {
  UpdateLiabilityCategoryUseCase(this._repository);

  final LiabilityRepository _repository;

  Future<Result<LiabilityEntity, CcFailure>> call(
    UpdateLiabilityCategoryParams params,
  ) async {
    if (params.categoryId.isEmpty) {
      return const Error(
        CcValidationFailure(
          PrjLocaleKeys.transaction_validation_category_required,
        ),
      );
    }

    final found = await _repository.findLiability(params.liabilityId);
    if (found.isError()) return Error(found.tryGetError()!);

    // A liability rebuilt from transactions only has no stored record to edit.
    final stored = found.tryGetSuccess();
    if (stored == null) {
      return const Error(CcValidationFailure(PrjLocaleKeys.app_error_general));
    }

    final updated = stored.copyWith(
      categoryId: params.categoryId,
      categoryIconCode: params.categoryIconCode,
      categoryIconFamily: params.categoryIconFamily,
      updatedAt: DateTime.now(),
    );
    final saved = await _repository.updateLiability(updated);
    if (saved.isError()) return Error(saved.tryGetError()!);
    return Success(updated);
  }
}
