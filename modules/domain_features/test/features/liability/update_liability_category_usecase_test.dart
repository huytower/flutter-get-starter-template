import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/domain/entities/liability_entity.dart';
import 'package:domain_features/features/liability/domain/repositories/liability_repository.dart';
import 'package:domain_features/features/liability/domain/usecases/update_liability_category_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';

class _FakeLiabilityRepository implements LiabilityRepository {
  _FakeLiabilityRepository(this.stored);

  LiabilityEntity? stored;
  LiabilityEntity? updated;

  @override
  Future<Result<LiabilityEntity?, CcFailure>> findLiability(String id) async =>
      Success(stored?.id == id ? stored : null);

  @override
  Future<Result<void, CcFailure>> updateLiability(
    LiabilityEntity liability,
  ) async {
    updated = liability;
    return const Success(null);
  }

  @override
  Future<Result<List<LiabilityEntity>, CcFailure>> getLiabilities() async =>
      Success([?stored]);

  @override
  Future<Result<void, CcFailure>> createLiability(LiabilityEntity liability) =>
      throw UnimplementedError();

  @override
  Future<Result<void, CcFailure>> deleteLiability(String id) =>
      throw UnimplementedError();
}

void main() {
  final stored = LiabilityEntity(
    id: 'loan-1',
    direction: LiabilityDirection.borrow,
    principalAmount: 5000,
    categoryId: 'old-category',
    categoryLabel: 'Car loan',
    categoryIconCode: 1,
    categoryIconFamily: 'old-family',
    walletId: 'wallet-1',
    repaymentMethod: LiabilityRepaymentMethod.lumpSum,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
  );

  const params = UpdateLiabilityCategoryParams(
    liabilityId: 'loan-1',
    categoryId: 'new-category',
    categoryIconCode: 2,
    categoryIconFamily: 'new-family',
  );

  test('changes the type and icon, and nothing else', () async {
    final repository = _FakeLiabilityRepository(stored);

    final result = await UpdateLiabilityCategoryUseCase(repository)(params);

    expect(result.isSuccess(), isTrue);
    final saved = repository.updated!;
    expect(saved.categoryId, 'new-category');
    expect(saved.categoryIconCode, 2);
    expect(saved.categoryIconFamily, 'new-family');
    // The name is how the debt transactions find the liability.
    expect(saved.categoryLabel, 'Car loan');
    expect(saved.principalAmount, 5000);
    expect(saved.walletId, 'wallet-1');
    expect(saved.createdAt, stored.createdAt);
  });

  test('fails when there is no stored liability to edit', () async {
    final repository = _FakeLiabilityRepository(null);

    final result = await UpdateLiabilityCategoryUseCase(repository)(params);

    expect(result.isError(), isTrue);
    expect(repository.updated, isNull);
  });

  test('requires a category', () async {
    final repository = _FakeLiabilityRepository(stored);

    final result = await UpdateLiabilityCategoryUseCase(repository)(
      const UpdateLiabilityCategoryParams(
        liabilityId: 'loan-1',
        categoryId: '',
      ),
    );

    expect(result.isError(), isTrue);
    expect(repository.updated, isNull);
  });
}
