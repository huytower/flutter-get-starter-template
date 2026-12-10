import 'dart:async';

import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/contracts/user_level_provider.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../../core/di/di.dart';
import '../../../../core/suggestion/location_suggestion_helper.dart';
import '../../../../core/suggestion/merchant_matcher.dart';
import '../../../../core/suggestion/time_based_suggestion_helper.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../../domain/usecases/get_monthly_recurring_match_usecase.dart';
import 'smart_suggestion.dart';
import 'suggestion_prefill_mixin.dart';
import 'transaction_form_controller.dart';

/// The expense form's smart suggestions: a past expense matched by the note
/// (merchant), by where the user is (location) or a monthly bill, plus the
/// category suggested for the time of day. Prefilling goes through
/// [SuggestionPrefillMixin]; AI-gated suggestions need the user level.
mixin ExpenseSuggestions on TransactionFormController, SuggestionPrefillMixin {
  TransactionRepository get transactionRepository;

  String? timeBasedSuggestedCategoryId;

  final Rx<TransactionEntity?> merchantMatchSuggestion = Rx<TransactionEntity?>(
    null,
  );

  final Rx<TransactionEntity?> locationMatchSuggestion = Rx<TransactionEntity?>(
    null,
  );

  final Rx<TransactionEntity?> billMatchSuggestion = Rx<TransactionEntity?>(
    null,
  );

  double? currentLat; // saved with a new expense
  double? currentLng;

  TransactionEntity? _lastLocationMatch;
  TransactionEntity? _lastBillMatch;
  bool _locationSuggestionLoaded = false;
  String? _dismissedLocationMatchId;

  /// The latest 100 expenses: what the matchers and the category order read.
  List<TransactionEntity> recentExpenses = [];
  MerchantMatcher _merchantMatcher = MerchantMatcher(const []);
  Timer? _merchantMatchDebounce;
  void refreshTimeBasedSuggestion() {
    timeBasedSuggestedCategoryId = suggestExpenseCategoryIdForHour(
      DateTime.now().hour,
    );
  }

  Future<void> loadRecentExpenses() async {
    final result = await transactionRepository.getTransactions(
      const CcPaginationRequest(page: 1, itemsPerPage: 100),
      type: TransactionType.expense,
    );
    result.when((transactions) {
      recentExpenses = transactions;
      _merchantMatcher = MerchantMatcher(transactions);
    }, (_) {});
  }

  void onNoteChanged() {
    _merchantMatchDebounce?.cancel();
    _merchantMatchDebounce = Timer(
      const Duration(milliseconds: 400),
      _runMerchantMatch,
    );
  }

  void _runMerchantMatch() {
    if (!getIt<UserLevelProvider>().status.canUseAiSmartEntry) {
      return;
    }
    merchantMatchSuggestion.value = _merchantMatcher.findBest(
      noteController.text,
    );
    _publishFallbackSuggestions();
  }

  void dismissMerchantMatch() {
    merchantMatchSuggestion.value = null;
    _publishFallbackSuggestions();
  }

  /// Pre-fills category/amount/wallet from the fuzzy-matched past expense —
  /// same "prefill, user still confirms" contract as [applyTemplate].
  Future<void> applyMerchantMatch(TransactionEntity match) async {
    await prefillFromTransaction(match);
    merchantMatchSuggestion.value = null;
    locationMatchSuggestion.value = null;
    billMatchSuggestion.value = null;
  }

  Future<void> refreshLocationSuggestion() async {
    if (_locationSuggestionLoaded) return;
    _locationSuggestionLoaded = true;

    locationMatchSuggestion.value = null;
    _lastLocationMatch = null;
    currentLat = null;
    currentLng = null;
    billMatchSuggestion.value = null;
    _lastBillMatch = null;
    final billLoad = _loadMonthlyBillSuggestion();
    await loadRecentExpenses();
    await _loadLocationSuggestion();
    await billLoad;
  }

  Future<void> refreshLocationIfMoved() async {
    if (!_locationSuggestionLoaded) return;
    if (!getIt<UserLevelProvider>().status.canUseAiSmartEntry) return;

    final position = await getIt<CcLocationService>().getCurrentPosition();
    if (position == null) return;

    final hasMoved =
        currentLat == null ||
        currentLng == null ||
        CcGeoPosition.distanceBetweenMeters(
              currentLat!,
              currentLng!,
              position.latitude,
              position.longitude,
            ) >
            locationMatchRadiusMeters;
    if (!hasMoved) return;

    _applyLocationFix(position.latitude, position.longitude);
  }

  Future<void> _loadLocationSuggestion() async {
    if (!getIt<UserLevelProvider>().status.canUseAiSmartEntry) {
      return;
    }

    final lastKnown = await getIt<CcLocationService>().getLastKnownPosition();
    if (lastKnown != null) {
      _applyLocationFix(lastKnown.latitude, lastKnown.longitude);
    }

    // Fire the real GPS lock in the background so the cached fix above (if
    // any) isn't held up waiting for it.
    unawaited(_refreshWithCurrentPosition());
  }

  Future<void> _refreshWithCurrentPosition() async {
    final position = await getIt<CcLocationService>().getCurrentPosition();
    if (position != null) {
      _applyLocationFix(position.latitude, position.longitude);
    }
  }

  void _applyLocationFix(double lat, double lng) {
    currentLat = lat;
    currentLng = lng;

    final candidates = recentExpenses
        .where((t) => t.lat != null && t.lng != null)
        .toList();

    _lastLocationMatch = findNearbyExpenseMatch(
      lat: lat,
      lng: lng,
      candidates: candidates,
    );
    _publishFallbackSuggestions();
  }

  Future<void> _loadMonthlyBillSuggestion() async {
    if (!getIt<UserLevelProvider>().status.canUseAiSmartEntry) {
      return;
    }

    final result = await getIt<GetMonthlyRecurringMatchUseCase>().call(
      type: TransactionType.expense,
    );
    _lastBillMatch = result.tryGetSuccess();
    _publishFallbackSuggestions();
  }

  void _publishFallbackSuggestions() {
    if (merchantMatchSuggestion.value == null) {
      locationMatchSuggestion.value =
          _lastLocationMatch?.id == _dismissedLocationMatchId
          ? null
          : _lastLocationMatch;
      billMatchSuggestion.value = _lastBillMatch;
    }
  }

  void hideSuggestionsWhileInactive() {
    merchantMatchSuggestion.value = null;
    locationMatchSuggestion.value = null;
    billMatchSuggestion.value = null;
  }

  void restoreActiveTabSuggestions() {
    _publishFallbackSuggestions();
  }

  void dismissLocationMatch() {
    _dismissedLocationMatchId = locationMatchSuggestion.value?.id;
    locationMatchSuggestion.value = null;
  }

  void dismissBillMatch() {
    billMatchSuggestion.value = null;
  }

  SmartSuggestion? get activeSuggestion {
    final merchantMatch = merchantMatchSuggestion.value;
    final billMatch = billMatchSuggestion.value;
    final locationMatch = locationMatchSuggestion.value;

    if (merchantMatch != null) {
      return SmartSuggestion(
        match: merchantMatch,
        icon: Icons.auto_awesome,
        hintKey: PrjLocaleKeys.transaction_merchant_match_hint,
      );
    }
    if (billMatch != null) {
      return SmartSuggestion(
        match: billMatch,
        icon: Icons.event_repeat,
        hintKey: PrjLocaleKeys.transaction_bill_match_hint,
      );
    }
    if (locationMatch != null) {
      return SmartSuggestion(
        match: locationMatch,
        icon: Icons.place,
        hintKey: PrjLocaleKeys.transaction_location_match_hint,
      );
    }
    return null;
  }

  String get suggestionCurrencyCode => currencyCode.value;

  Future<void> applyActiveSuggestion() async {
    final merchantMatch = merchantMatchSuggestion.value;
    if (merchantMatch != null) {
      await applyMerchantMatch(merchantMatch);
      return;
    }
    final billMatch = billMatchSuggestion.value;
    if (billMatch != null) {
      await applyBillMatch(billMatch);
      return;
    }
    final locationMatch = locationMatchSuggestion.value;
    if (locationMatch != null) await applyLocationMatch(locationMatch);
  }

  void dismissActiveSuggestion() {
    if (merchantMatchSuggestion.value != null) {
      dismissMerchantMatch();
    } else if (billMatchSuggestion.value != null) {
      dismissBillMatch();
    } else {
      dismissLocationMatch();
    }
  }

  Future<void> applyLocationMatch(TransactionEntity match) async {
    await prefillFromTransaction(match);
    locationMatchSuggestion.value = null;
    _lastLocationMatch = null;
    _dismissedLocationMatchId = null;
  }

  Future<void> applyBillMatch(TransactionEntity match) async {
    await prefillFromTransaction(match);
    billMatchSuggestion.value = null;
    _lastBillMatch = null;
  }

  /// Clears every suggestion and what is remembered for them (form reset).
  void resetSuggestions() {
    merchantMatchSuggestion.value = null;
    locationMatchSuggestion.value = null;
    billMatchSuggestion.value = null;
    _lastLocationMatch = null;
    _lastBillMatch = null;
    _dismissedLocationMatchId = null;
  }

  void disposeSuggestions() => _merchantMatchDebounce?.cancel();
}
