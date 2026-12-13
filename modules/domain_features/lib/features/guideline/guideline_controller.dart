import 'dart:async';

import 'package:app_config/export_app_config.dart';
import 'package:domain_features/core/contracts/user_level_provider.dart';
import 'package:domain_features/core/domain/entities/user_level_status_entity.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:injectable/injectable.dart';
import 'package:message/export_message.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:theme/export_theme.dart';

import '../liability/domain/usecases/get_liability_balances_usecase.dart';
import '../wallet/domain/repositories/wallet_repository.dart';

@lazySingleton
class GuidelineController extends GetxController {
  GuidelineController(
    this._userLevelController,
    this._walletRepository,
    this._getLiabilityBalances,
  );

  final UserLevelProvider _userLevelController;
  final WalletRepository _walletRepository;
  final GetLiabilityBalancesUseCase _getLiabilityBalances;

  /// The 6 LV1 tasks (the LV2 requirement, one shared list), then the two
  /// unlocked later. Where each is done: birth_year → Profile birth year;
  /// categories → CategorySettingsPage; wallet_balance → edit Cash wallet;
  /// budget_limit → BudgetLimitListPage; min_living → AddBudgetLimitSheet
  /// (bolt); first_transaction → ExpenseForm; investment / liability → Budget
  /// Allocation add sheet + the Transaction tab.
  final List<String> taskSequence = [
    ...UserLevelStatusEntity.lv1GuidelineTaskIds,
    'investment',
    'liability',
  ];

  final Map<String, Color> taskColors = {
    'birth_year': PrjColors.guidelineBirthYear,
    'categories': PrjColors.guidelineCategories,
    'wallet_balance': PrjColors.guidelineWalletBalance,
    'budget_limit': PrjColors.guidelineBudgetLimit,
    'min_living': PrjColors.guidelineMinLiving,
    'first_transaction': PrjColors.guidelineFirstTransaction,
    'investment': PrjColors.guidelineInvestment,
    'liability': PrjColors.guidelineLiability,
  };

  final RxList<String> completedTasks = <String>[].obs;

  /// Trigger for the bounce animation on the tab bar.
  final RxInt bounceTrigger = 0.obs;

  /// Whether the descriptive text labels on guideline badges are hidden.
  /// Users can tap a bubble to hide all of them.
  final RxBool hasDescriptionHidden = false.obs;

  /// Whether the large guideline banner in the page header is hidden.
  /// Users can swipe to hide it.
  final RxBool hasBannerHidden = false.obs;

  /// True once the user has created their first investment position.
  /// Controls where the investment guideline badge points:
  /// - false -> Budget Allocation tab + Add Investment button
  /// - true  -> Transaction tab + Investment record
  final RxBool hasCreatedFirstInvestment = false.obs;

  /// True once the user has created their first liability (debt/loan).
  /// Controls where the liability guideline badge points:
  /// - false -> Budget Allocation tab + Add Liability button
  /// - true  -> Transaction tab + Liability record
  final RxBool hasCreatedFirstLiability = false.obs;

  @override
  void onInit() {
    super.onInit();
    final saved = PrjAppStorage.instance.completedGuidelineTaskIds;
    if (saved != null) {
      completedTasks.assignAll(saved);
    }
    _restoreTaskStatus();

    // Reset visibility states when the current step changes.
    // This ensures the description/banner is shown for the new step even if
    // the user dismissed them for the previous step.
    ever(completedTasks, (_) {
      hasDescriptionHidden.value = false;
      hasBannerHidden.value = false;
    });
  }

  Future<void> _restoreTaskStatus() async {
    _restoreInvestmentStatus();
    _restoreLiabilityStatus();
  }

  Future<void> _restoreInvestmentStatus() async {
    if (hasCreatedFirstInvestment.value) return;

    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('has_created_first_investment') ?? false) {
      hasCreatedFirstInvestment.value = true;
      return;
    }

    try {
      final walletsResult = await _walletRepository.getWallets();
      if (walletsResult.tryGetSuccess()?.any(
            (w) => w.type == WalletType.investment,
          ) ??
          false) {
        hasCreatedFirstInvestment.value = true;
        await prefs.setBool('has_created_first_investment', true);
      }
    } catch (_) {
      // Wallet data not ready yet; will be checked on next signal.
    }
  }

  Future<void> _restoreLiabilityStatus() async {
    if (hasCreatedFirstLiability.value) return;

    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('has_created_first_liability') ?? false) {
      hasCreatedFirstLiability.value = true;
      return;
    }

    try {
      final balancesResult = await _getLiabilityBalances();
      if (balancesResult.tryGetSuccess()?.isNotEmpty ?? false) {
        hasCreatedFirstLiability.value = true;
        await prefs.setBool('has_created_first_liability', true);
      }
    } catch (_) {
      // Liability data not ready yet.
    }
  }

  /// Filtered list of tasks available at the user's current level & VIP status.
  List<String> get activeTaskSequence {
    final status = _userLevelController.status;
    return taskSequence.where((taskId) {
      if (taskId == 'investment' && !status.canUseInvestment) return false;
      if (taskId == 'liability' && !status.canUseLiability) return false;
      return true;
    }).toList();
  }

  bool hasTaskCompleted(String taskId) => completedTasks.contains(taskId);

  String? get currentTaskId {
    for (final taskId in activeTaskSequence) {
      if (!completedTasks.contains(taskId)) {
        return taskId;
      }
    }
    return null;
  }

  Color get currentColor {
    final activeId = currentTaskId;
    if (activeId == null) return PrjColors.guidelineInvestment;
    return taskColors[activeId] ?? PrjColors.guidelineInvestment;
  }

  int get currentStep {
    final active = activeTaskSequence;
    final activeId = currentTaskId;
    return (activeId != null)
        ? active.indexOf(activeId) + 1
        : active.length + 1;
  }

  bool hasTaskActive(String taskId) => currentTaskId == taskId;

  /// Returns 0: Budget Allocation, 1: Transaction, 2: Profile
  int get activeTabIndex {
    final activeId = currentTaskId;
    if (activeId == null) return -1;

    if (activeId == 'birth_year' || activeId == 'categories') {
      return 2; // Profile tab
    }
    if (activeId == 'wallet_balance' ||
        activeId == 'budget_limit' ||
        activeId == 'min_living') {
      return 0; // Budget Allocation tab
    }
    if (activeId == 'first_transaction') {
      return 1; // Transaction tab
    }
    if (activeId == 'investment') {
      return hasCreatedFirstInvestment.value ? 1 : 0;
    }
    if (activeId == 'liability') {
      return hasCreatedFirstLiability.value ? 1 : 0;
    }
    return -1;
  }

  void triggerBounce() {
    bounceTrigger.value++;
  }

  Future<void> completeTask(String taskId) async {
    if (!taskSequence.contains(taskId)) return;
    if (completedTasks.contains(taskId)) return;

    completedTasks.add(taskId);
    PrjAppStorage.instance.completedGuidelineTaskIds = completedTasks.toList();
    await PrjAppStorage.instance.save();

    unawaited(_userLevelController.refresh());
  }

  /// Call after the user successfully creates their first investment
  /// position. Moves the guideline badge from Budget Allocation to the
  /// Transaction tab so they can review their new investment record.
  Future<void> setInvestmentCreated() async {
    if (hasCreatedFirstInvestment.value) return;
    hasCreatedFirstInvestment.value = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_created_first_investment', true);
    triggerBounce();
  }

  /// Call after the user successfully creates their first liability record.
  /// Moves the guideline badge from Budget Allocation to the Transaction tab.
  Future<void> setLiabilityCreated() async {
    if (hasCreatedFirstLiability.value) return;
    hasCreatedFirstLiability.value = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_created_first_liability', true);
    triggerBounce();
  }

  /// Resets all completed guideline tasks, showing the guide banner again.
  Future<void> resetGuideline() async {
    PrjAppStorage.instance.completedGuidelineTaskIds = [];
    await PrjAppStorage.instance.save();
    await reloadForAccount();
  }

  /// Re-reads progress from storage (another account's settings were loaded);
  /// first investment / liability are re-derived from that account's data.
  Future<void> reloadForAccount() async {
    completedTasks.assignAll(
      PrjAppStorage.instance.completedGuidelineTaskIds ?? const [],
    );
    hasCreatedFirstInvestment.value = false;
    hasCreatedFirstLiability.value = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('has_created_first_investment');
    await prefs.remove('has_created_first_liability');
    await _restoreTaskStatus();
    triggerBounce();
  }

  int get remainingGuidelineStep {
    final active = activeTaskSequence;
    final activeCompletedCount = active
        .where((t) => completedTasks.contains(t))
        .length;
    return (active.length - activeCompletedCount).clamp(0, active.length);
  }

  String get bannerTitle => el.tr(
    PrjLocaleKeys.guideline_banner_title_in_progress,
    namedArgs: {'remaining': remainingGuidelineStep.toString()},
  );

  String get bannerDescription {
    if (currentTaskId == null) {
      return el.tr(PrjLocaleKeys.guideline_banner_desc_completed);
    }
    switch (currentTaskId) {
      case 'birth_year':
        return el.tr(PrjLocaleKeys.guideline_banner_desc_birth_year);
      case 'categories':
        return el.tr(PrjLocaleKeys.guideline_banner_desc_categories);
      case 'wallet_balance':
        return el.tr(PrjLocaleKeys.guideline_banner_desc_wallet_balance);
      case 'budget_limit':
        return el.tr(PrjLocaleKeys.guideline_banner_desc_budget_limit);
      case 'min_living':
        return el.tr(PrjLocaleKeys.guideline_banner_desc_min_living);
      case 'first_transaction':
        return el.tr(PrjLocaleKeys.guideline_banner_desc_first_transaction);
      case 'investment':
        return el.tr(PrjLocaleKeys.guideline_banner_desc_investment);
      case 'liability':
        return el.tr(PrjLocaleKeys.guideline_banner_desc_liability);
      default:
        return el.tr(PrjLocaleKeys.guideline_banner_desc_default);
    }
  }
}
