import 'dart:async';

import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:domain_features/features/category/export_category.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../../core/quick_entry/quick_entry_host.dart';
import '../../../../core/quick_entry/quick_entry_parser_helper.dart';
import '../../domain/entities/smart_entry_input.dart';
import '../../domain/usecases/parse_smart_entry_usecase.dart';
import '../helper/receipt_image_picker_helper.dart';
import 'quick_entry_category_cache.dart';
import 'quick_entry_handler.dart';
import 'quick_entry_image_input.dart';
import 'quick_entry_navigation_bar_hold.dart';
import 'quick_entry_result_delivery.dart';
import 'quick_entry_text_input.dart';
import 'quick_entry_voice_input.dart';
import 'smart_entry_preview_state.dart';

typedef QuickEntryCloudResult = ({
  List<ParsedTransactionEntity> rows,
  String? errorKey,
});

/// Shared "AI Smart Entry" quick-entry capability: a free-text field with
/// mic dictation and receipt-photo scan, parsed locally then escalated to
/// Gemini (see [ParseSmartEntryUseCase], which enforces the daily cap).
///
/// What was read goes to [deliverQuickEntryRows]: one clear entry fills the
/// form, anything else opens the preview sheet.
///
/// Owned by each form controller (`quickEntry`); the controller calls
/// [initQuickEntry]/[disposeQuickEntry]/[resetQuickEntry] from its own
/// `onInit`/`onClose`/reset. Per-form behaviour comes from the hooks on
/// [QuickEntryHost].
class QuickEntrySession with WidgetsBindingObserver {
  QuickEntrySession(this.host, this.handler);

  /// The form this session fills in; also supplies the per-form hooks
  /// (category type, groups, direction, how a category is applied, ...).
  final QuickEntryHost host;
  final QuickEntryHandler handler;

  final TextEditingController quickEntryController = TextEditingController();
  final RxBool hasParsingQuickEntry = false.obs;
  final RxBool hasListeningQuickEntry = false.obs;
  final RxBool hasVip = false.obs;

  /// Locale key for an inline status message; null means nothing to show.
  final Rx<String?> quickEntryErrorKey = Rx<String?>(null);

  bool _quickEntryDisposed = false;

  bool get hasQuickEntryDisposed => _quickEntryDisposed;

  /// Bumped by [resetQuickEntry] to invalidate any submission still in
  /// flight, so a stale cloud response can't overwrite a newer entry.
  int _quickEntryGeneration = 0;

  /// Completes to give up the cloud call in flight; null between calls.
  Completer<void>? _cloudCancel;

  /// Call from the host's `onInit`.
  void initQuickEntry() {
    WidgetsBinding.instance.addObserver(this);
    quickEntryController.addListener(_text.onTextChanged);
    _barHold.start();
    refreshQuickEntryCategories();
  }

  /// Call from the host's `onClose`.
  void disposeQuickEntry() {
    WidgetsBinding.instance.removeObserver(this);
    _quickEntryDisposed = true;
    abandonQuickEntryParse();
    _barHold.dispose();
    quickEntryController
      ..removeListener(_text.onTextChanged)
      ..dispose();
    // Only stops it if this instance holds it — the recognizer is a global singleton.
    unawaited(_voice.cancelVoiceQuickEntry());
  }

  /// Nothing runs for a screen the user has left (another app, the home
  /// screen, the app closing): the microphone is closed and a cloud call in
  /// flight is dropped, so neither keeps memory, the radio or the battery
  /// busy. What was already read stays: a typed entry keeps its text; words
  /// still being dictated are discarded.
  ///
  /// Not on `inactive`: a permission dialog or the notification shade also
  /// make the app inactive. And only a cloud call is dropped: picking a photo
  /// sends the app to the background by itself.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.hidden &&
        state != AppLifecycleState.paused &&
        state != AppLifecycleState.detached) {
      return;
    }
    unawaited(_voice.cancelVoiceQuickEntry());
    if (_cloudCancel != null) abandonQuickEntryParse();
  }

  /// Bumps the generation to invalidate any in-flight cloud call.
  void resetQuickEntry() {
    host.pendingPrefillCategoryId.value = null;
    quickEntryController.clear();
    abandonQuickEntryParse();
  }

  /// Drops the parse in flight, if any (the user cleared the field): its
  /// answer is ignored and the field unlocks at once.
  void abandonQuickEntryParse() {
    quickEntryErrorKey.value = null;
    _quickEntryGeneration++;
    hasParsingQuickEntry.value = false;
    final cancel = _cloudCancel;
    if (cancel != null && !cancel.isCompleted) cancel.complete();
  }

  late final QuickEntryCategoryCache _categories = QuickEntryCategoryCache(
    host,
    handler.parser,
  );

  /// Reloads the categories a parse may resolve to; see
  /// [QuickEntryCategoryCache.refresh].
  Future<void> refreshQuickEntryCategories() => _categories.refresh();

  CategoryEntity? findQuickEntryCategory(String id) => _categories.find(id);

  /// Whether [result]'s category is unusable in this form.
  bool hasCategoryMissingFor(ParsedTransactionEntity result) =>
      _categories.hasMissingFor(result);

  /// The default for [QuickEntryHost.quickEntryAvailableCategoryIds].
  List<String> get loadedCategoryIds => _categories.ids;

  /// One submission's generation token: `isCurrent` reports whether
  /// [resetQuickEntry] has since invalidated it; `resetIfCurrent` clears
  /// [hasParsingQuickEntry] only if it's still the active one.
  (bool Function(), VoidCallback) trackQuickEntryGeneration() {
    final generation = _quickEntryGeneration;
    bool hasCurrent() =>
        !_quickEntryDisposed && generation == _quickEntryGeneration;
    void resetIfCurrent() {
      if (hasCurrent()) hasParsingQuickEntry.value = false;
    }

    return (hasCurrent, resetIfCurrent);
  }

  late final QuickEntryTextInput _text = QuickEntryTextInput(this);

  /// Explicit "done" trigger (submit button / finished dictation) — the only
  /// path that calls the cloud AI; see [QuickEntryTextInput.submitQuickEntry].
  Future<void> submitQuickEntry(BuildContext context) =>
      _text.submitQuickEntry(context);

  late final QuickEntryImageInput _image = QuickEntryImageInput(this);
  late final QuickEntryVoiceInput _voice = QuickEntryVoiceInput(this);
  late final QuickEntryNavigationBarHold _barHold = QuickEntryNavigationBarHold(
    this,
  );

  /// The camera button: source sheet, AI consent, pick, parse; see
  /// [QuickEntryImageInput.scanReceipt].
  Future<void> scanReceipt(BuildContext context) => _image.scanReceipt(context);

  /// Gallery leg of [scanReceipt], called with the parse lock held: one photo
  /// here, several in [QuickEntryBatchSession].
  Future<void> submitQuickEntryFromGallery(BuildContext context) =>
      _image.submitQuickEntryFromImage(context, fromCamera: false);

  /// Sends picked receipt photos to the cloud AI: the first one here;
  /// [QuickEntryBatchSession] reads them all.
  Future<void> resolvePickedReceipts(
    BuildContext context,
    List<ReceiptImage> images,
  ) => _image.resolvePickedReceipt(context, images.first);

  /// Parses a receipt photo Android kept after closing the app mid-pick.
  Future<void> recoverLostReceipt(BuildContext context) =>
      _image.recoverLostReceipt(context);

  Future<void> toggleVoiceQuickEntry(BuildContext context) =>
      _voice.toggleVoiceQuickEntry(context);

  /// Stops a dictation without submitting it (leaving the tab).
  Future<void> cancelVoiceQuickEntry() => _voice.cancelVoiceQuickEntry();

  /// Default for [QuickEntryHost.applyQuickEntryCategory]: marks
  /// the id for the category picker and selects it right away when cached,
  /// so the form can be submitted without waiting for the picker to remount.
  void applyCategoryDefault(String categoryId) {
    host.pendingPrefillCategoryId.value = categoryId;
    final category = findQuickEntryCategory(categoryId);
    if (category != null) host.applyResolvedCategory(category);
  }

  /// Fills the form with whichever fields [result] resolved; a null field is
  /// left at the form's existing default for the user to fill in by hand.
  void applyQuickEntryParse(ParsedTransactionEntity result) {
    '[AI_PARSING] 📥 Applying parse result | hasAmount=${result.amount != null} category=${result.categoryId} wallet=${result.walletId}'
        .Log('QuickEntrySession');
    host.amountStr.value = result.amount?.toString() ?? '0';
    if (result.categoryId != null) {
      host.applyQuickEntryCategory(result.categoryId!);
    }
    if (result.walletId != null) {
      host.setWalletId(result.walletId!);
    }
    host.setParsedDate(result.date);
    if (result.note != null) host.noteController.text = result.note!;
    quickEntryController.clear();
  }

  late final QuickEntryResultDelivery _delivery = QuickEntryResultDelivery(
    this,
  );

  /// One clear entry fills this form; anything else opens the preview sheet.
  /// See [QuickEntryResultDelivery.deliver].
  Future<void> deliverQuickEntryRows(
    BuildContext context,
    List<ParsedTransactionEntity> rows,
  ) => _delivery.deliver(context, rows);

  /// See [QuickEntryResultDelivery.hasClearRow].
  bool hasClearQuickEntryRow(ParsedTransactionEntity row) =>
      _delivery.hasClearRow(row);

  List<String> get quickEntryCloudCategoryTypes => [
    host.quickEntryCategoryType,
  ];

  int get quickEntryCloudMaxTransactions => 1;

  bool get quickEntryCommitsDirectly => false;

  Future<QuickEntryCloudResult> runSmartEntry({
    required SmartEntryInput input,
    required ParsedTransactionEntity local,
    String? languageCode,
  }) async {
    final cancel = _cloudCancel = Completer<void>();
    final result = await Future.any([
      handler.parser.parseSmart(
        input: input,
        categoryTypes: quickEntryCloudCategoryTypes,
        groupIds: host.quickEntryCategoryGroupIds,
        languageCode: languageCode,
        maxTransactions: quickEntryCloudMaxTransactions,
        localResult: local,
      ),
      cancel.future.then((_) => null),
    ]);
    if (identical(_cloudCancel, cancel)) _cloudCancel = null;
    // Given up (the app left the screen): the answer, if it ever comes, is
    // not looked at, and the callers see a stale generation.
    if (result == null) {
      return (rows: const <ParsedTransactionEntity>[], errorKey: null);
    }
    final failure = result.tryGetError();
    if (failure != null) {
      '[AI_PARSING] [GEMINI] ❌ Smart entry failed | ${failure.message}'.Log(
        'QuickEntrySession',
      );
    }
    final rows = result.tryGetSuccess() ?? const <ParsedTransactionEntity>[];
    handler.analytics.logParse(input, rows: rows.length, failure: failure);
    return (
      rows: rows,
      errorKey: switch (failure?.message) {
        ParseSmartEntryUseCase.geminiDisabledReason =>
          PrjLocaleKeys.report_ai_advice_gemini_disabled,
        ParseSmartEntryUseCase.deviceNotGenuineReason =>
          PrjLocaleKeys.quick_entry_device_not_genuine,
        ParseSmartEntryUseCase.dailyLimitReachedReason =>
          PrjLocaleKeys.quick_entry_daily_limit_reached,
        ParseSmartEntryUseCase.cloudDisabledReason ||
        ParseSmartEntryUseCase.timeoutReason =>
          PrjLocaleKeys.quick_entry_ai_unavailable,
        _ => null,
      },
    );
  }

  Future<SmartEntryCommitResult> commitQuickEntryRows(
    BuildContext context,
    List<ParsedTransactionEntity> rows,
  ) async {
    applyQuickEntryParse(rows.first);
    return SmartEntryCommitResult(saved: rows.length);
  }
}
