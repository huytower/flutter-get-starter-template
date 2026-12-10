import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/contracts/financial_refresh_provider.dart';
import 'package:domain_features/core/domain/entities/liability_entity.dart';
import 'package:domain_features/features/firestore/guest_login_prompt_service.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:injectable/injectable.dart';
import 'package:multiple_result/multiple_result.dart';

import '../../domain/usecases/create_liability_usecase.dart';
import '../../domain/usecases/get_liability_balances_usecase.dart';
import '../../domain/usecases/update_liability_category_usecase.dart';
import 'borrow_form_controller.dart';
import 'lend_form_controller.dart';
import 'liability_list_controller.dart';

/// What the add-liability sheet writes: a new liability, or the new type of an
/// existing one, and the reload of every screen that shows liabilities.
@injectable
class AddLiabilityWriter {
  AddLiabilityWriter(
    this._createLiability,
    this._getLiabilityBalances,
    this._updateCategory,
    this._refresh,
    this._guestPrompt,
  );

  final CreateLiabilityUseCase _createLiability;
  final GetLiabilityBalancesUseCase _getLiabilityBalances;
  final UpdateLiabilityCategoryUseCase _updateCategory;
  final FinancialRefreshProvider _refresh;
  final GuestLoginPromptService _guestPrompt;

  /// Whether a liability of [direction] is already called [name] (any case).
  Future<bool> hasDuplicateName({
    required String direction,
    required String name,
  }) async {
    final existing = await _getLiabilityBalances();
    if (!existing.isSuccess()) return false;
    return existing.tryGetSuccess()!.any(
      (b) =>
          b.liability.direction == direction &&
          b.liability.categoryLabel.trim().toLowerCase() == name.toLowerCase(),
    );
  }

  Future<Result<LiabilityEntity, CcFailure>> create(
    CreateLiabilityParams params,
  ) => _createLiability(params);

  Future<Result<LiabilityEntity, CcFailure>> updateCategory(
    UpdateLiabilityCategoryParams params,
  ) => _updateCategory(params);

  /// Offers a guest to sign in after a save, when the prompt is due.
  Future<void> maybeShowGuestPrompt(BuildContext context) =>
      _guestPrompt.maybeShow(context);

  /// Reloads what shows liabilities: the dashboard, the list and the forms.
  void refreshLists() {
    _refresh.refreshBudgetAllocation();
    if (Get.isRegistered<LiabilityListController>()) {
      Get.find<LiabilityListController>().load();
    }
    if (Get.isRegistered<BorrowFormController>()) {
      Get.find<BorrowFormController>().loadLiabilities();
    }
    if (Get.isRegistered<LendFormController>()) {
      Get.find<LendFormController>().loadLiabilities();
    }
  }
}
