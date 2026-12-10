import 'dart:async';

import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:domain_features/features/category/export_category.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../../core/quick_entry/quick_entry_parser_helper.dart';
import '../../domain/entities/smart_entry_input.dart';
import '../../domain/usecases/parse_smart_entry_usecase.dart';
import '../helper/receipt_image_picker_helper.dart';
import 'quick_entry_auto_save_helper.dart';
import 'quick_entry_category_cache.dart';
import 'quick_entry_cloud_runner.dart';
import 'quick_entry_handler.dart';
import 'quick_entry_image_input.dart';
import 'quick_entry_preview.dart';
import 'quick_entry_text_input.dart';
import 'quick_entry_voice_input.dart';
import 'smart_entry_preview_state.dart';
import 'transaction_form_controller.dart';

/// Shared "AI Smart Entry" quick-entry capability: a free-text field with
/// mic dictation and receipt-photo scan, parsed locally then always
/// escalated to Gemini (see [ParseSmartEntryUseCase], which enforces the
/// daily cap).
///
/// Owned by each form controller (`quickEntry`); the controller calls
/// [initQuickEntry]/[disposeQuickEntry]/[resetQuickEntry] from its own
/// `onInit`/`onClose`/reset. Per-form behaviour comes from the hooks on
/// [TransactionFormController].
class QuickEntrySession with WidgetsBindingObserver {
  QuickEntrySession(this.host, this.handler);

  /// The form this session fills in; also supplies the per-form hooks
  /// (category type, groups, direction, how a category is applied, ...).
  final TransactionFormController host;
  final QuickEntryHandler handler;

  final TextEditingController quickEntryController = TextEditingController();
  final Rx<ParsedTransactionEntity?> quickEntrySuggestion =
      Rx<ParsedTransactionEntity?>(null);
  final RxBool hasParsingQuickEntry = false.obs;
  final RxBool hasListeningQuickEntry = false.obs;

  final QuickEntryAutoSaveHelper _autoSaveHelper = QuickEntryAutoSaveHelper();

  /// Remaining seconds until auto-save triggers. VIP only.
  RxInt get autoSaveCountdown => _autoSaveHelper.autoSaveCountdown;
  final RxBool hasVip = false.obs;

  /// Locale key for an inline status message; null means nothing to show.
  final Rx<String?> quickEntryErrorKey = Rx<String?>(null);

  bool _quickEntryDisposed = false;

  bool get hasQuickEntryDisposed => _quickEntryDisposed;

  /// Bumped by [resetQuickEntry] to invalidate any submission still in
  /// flight, so a stale cloud response can't overwrite a newer entry.
  int _quickEntryGeneration = 0;

  /// Call from the host's `onInit`.
  void initQuickEntry() {
    WidgetsBinding.instance.addObserver(this);
    quickEntryController.addListener(_text.onTextChanged);
    refreshQuickEntryCategories();
  }

  /// Call from the host's `onClose`.
  void disposeQuickEntry() {
    WidgetsBinding.instance.removeObserver(this);
    _quickEntryDisposed = true;
    _text.dispose();
    cancelAutoSaveCountdown();
    quickEntryController
      ..removeListener(_text.onTextChanged)
      ..dispose();
    // Only stop it if this instance holds it — the recognizer is a global singleton.
    if (hasListeningQuickEntry.value) {
      unawaited(handler.speech.stopListening());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      cancelAutoSaveCountdown();
    }
  }

  /// Bumps the generation to invalidate any in-flight cloud call.
  void resetQuickEntry() {
    cancelAutoSaveCountdown();
    host.pendingPrefillCategoryId.value = null;
    quickEntrySuggestion.value = null;
    quickEntryErrorKey.value = null;
    quickEntryController.clear();
    _quickEntryGeneration++;
    hasParsingQuickEntry.value = false;
  }

  void cancelAutoSaveCountdown() => _autoSaveHelper.cancelAutoSave();

  void cancelAutoSaveManually() {
    cancelAutoSaveCountdown();
    // Also clear the suggestion so it doesn't linger after a manual cancel
    quickEntrySuggestion.value = null;
  }

  Future<void> startAutoSaveTimer(BuildContext context) async {
    _autoSaveHelper.startAutoSaveTimer(
      context: context,
      hasSelectableCategory: host.quickEntryHasSelectableCategory,
      onSave: () {
        final suggestion = quickEntrySuggestion.value;
        if (suggestion != null) {
          applyQuickEntryParse(suggestion);
          host.submitForm(context);
        }
      },
    );
  }

  @protected
  void startAutoSaveCountdown(VoidCallback onElapsed) {
    _autoSaveHelper.startAutoSaveCountdown(onElapsed);
  }

  late final QuickEntryCategoryCache _categories = QuickEntryCategoryCache(
    host,
    handler.parser,
  );

  /// Reloads the categories a parse may resolve to; see
  /// [QuickEntryCategoryCache.refresh].
  Future<void> refreshQuickEntryCategories() => _categories.refresh();

  CategoryEntity? findQuickEntryCategory(String id) => _categories.find(id);

  /// Display label for a suggestion, e.g. "50.00k · Cà phê · 12/08".
  String quickEntryResultLabel(ParsedTransactionEntity result) =>
      _categories.labelFor(result);

  /// Whether the published suggestion's category is unusable in this form.
  bool get hasQuickEntryCategoryMissing {
    final suggestion = quickEntrySuggestion.value;
    if (suggestion == null) return false;
    return hasCategoryMissingFor(suggestion);
  }

  /// Like [hasQuickEntryCategoryMissing], for a parse not yet published to
  /// [quickEntrySuggestion] (that getter would score the previous keystroke).
  bool hasCategoryMissingFor(ParsedTransactionEntity result) =>
      _categories.hasMissingFor(result);

  bool get hasQuickEntryCategoryInvalid => hasQuickEntryCategoryMissing;

  /// The default for [TransactionFormController.quickEntryAvailableCategoryIds].
  List<String> get loadedCategoryIds => _categories.ids;

  /// Cancels auto-save and reports why when this form has nothing to save
  /// into. Returns true when auto-save was blocked.
  ///
  /// No snackbar: the suggestion chip already shows
  /// [PrjLocaleKeys.quick_entry_category_missing] via
  /// [hasQuickEntryCategoryInvalid].
  bool blockAutoSaveWhenNoCategory(String stage) {
    if (host.quickEntryHasSelectableCategory) return false;

    cancelAutoSaveCountdown();
    '[AI_PARSING] ⛔ Auto-save blocked | stage=$stage | '
            'no category/asset defined for this tab'
        .Log('QuickEntrySession');
    return true;
  }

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

  /// Reentrancy gate for receipt-photo entry; see [QuickEntryImageInput].
  bool beginQuickEntryImage() => _image.beginQuickEntryImage();
  void cancelQuickEntryImage() => _image.cancelQuickEntryImage();

  Future<void> submitQuickEntryFromImage(
    BuildContext context, {
    required bool fromCamera,
  }) => _image.submitQuickEntryFromImage(context, fromCamera: fromCamera);

  Future<void> resolvePickedReceipt(
    BuildContext context,
    ReceiptImage picked,
  ) => _image.resolvePickedReceipt(context, picked);

  Future<void> toggleVoiceQuickEntry(BuildContext context) =>
      _voice.toggleVoiceQuickEntry(context);

  /// Default for [TransactionFormController.applyQuickEntryCategory]: marks
  /// the id for the category picker and selects it right away when cached.
  void applyCategoryDefault(String categoryId) {
    host.pendingPrefillCategoryId.value = categoryId;

    // Select it right away when cached, so canSubmit is true for auto-save
    // without waiting for the category grid to remount.
    final category = findQuickEntryCategory(categoryId);
    if (category != null) {
      host.applyResolvedCategory(category);
    }
  }

  /// Pre-fills whichever fields [result] resolved; a null field is left at
  /// the form's existing default for the user to fill in by hand.
  void applyQuickEntryParse(ParsedTransactionEntity result) {
    cancelAutoSaveCountdown();
    '[AI_PARSING] 📥 Applying parse result | result=${result.toJson()}'.Log(
      'QuickEntrySession',
    );
    if (result.amount != null) {
      host.amountStr.value = result.amount!.toString();
    } else {
      host.amountStr.value = '0';
    }

    if (result.categoryId != null) {
      host.applyQuickEntryCategory(result.categoryId!);
    }
    if (result.walletId != null) {
      host.setWalletId(result.walletId!);
    }
    host.setParsedDate(result.date);
    if (result.note != null) host.noteController.text = result.note!;
    quickEntrySuggestion.value = null;
    quickEntryController.clear();
  }

  void dismissQuickEntrySuggestion() {
    quickEntrySuggestion.value = null;
  }

  List<String> get quickEntryCloudCategoryTypes => [
    host.quickEntryCategoryType,
  ];

  int get quickEntryCloudMaxTransactions => 1;

  bool get quickEntryCommitsDirectly => false;

  Future<QuickEntryCloudResult> runSmartEntry({
    required SmartEntryInput input,
    required ParsedTransactionEntity local,
    String? languageCode,
  }) {
    return QuickEntryCloudRunner.run(
      handler.parser,
      input: input,
      local: local,
      categoryTypes: quickEntryCloudCategoryTypes,
      groupIds: host.quickEntryCategoryGroupIds,
      maxTransactions: quickEntryCloudMaxTransactions,
      languageCode: languageCode,
    );
  }

  Future<void> presentQuickEntryPreview(
    BuildContext context,
    List<ParsedTransactionEntity> rows,
  ) => QuickEntryPreview.present(this, context, rows);

  Future<SmartEntryCommitResult> commitQuickEntryRows(
    BuildContext context,
    List<ParsedTransactionEntity> rows,
  ) async {
    applyQuickEntryParse(rows.first);
    return SmartEntryCommitResult(saved: rows.length);
  }
}
