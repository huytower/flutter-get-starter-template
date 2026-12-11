import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import '../../../profile/presentation/widgets/ai_consent_sheet.dart';
import '../../domain/entities/parsed_transaction_entity.dart';
import '../../domain/entities/smart_entry_input.dart';
import '../helper/receipt_image_picker_helper.dart';
import '../widgets/receipt_source_sheet.dart';
import 'quick_entry_session.dart';

/// Receipt-photo quick entry: source sheet, consent, picking the image,
/// sending it to the cloud AI and showing the result. Owned by a
/// [QuickEntrySession].
class QuickEntryImageInput {
  QuickEntryImageInput(this._session);

  final QuickEntrySession _session;

  /// Takes the parse lock for a scan. False when AI entry is not allowed, or
  /// a parse or a dictation is already running.
  bool _beginScan() {
    if (!_session.handler.parser.canUseAiSmartEntry) return false;
    if (_session.hasParsingQuickEntry.value ||
        _session.hasListeningQuickEntry.value) {
      return false;
    }
    _session.quickEntryErrorKey.value = null;
    _session.hasParsingQuickEntry.value = true;
    return true;
  }

  /// The camera button's whole flow. The lock is taken before the source
  /// sheet, so it covers that round trip, and is released on every exit —
  /// a dismissed sheet, a page that went away, an exception.
  Future<void> scanReceipt(BuildContext context) async {
    if (!_beginScan()) return;
    final (_, resetParsingIfCurrent) = _session.trackQuickEntryGeneration();
    try {
      final fromCamera = await ReceiptSourceSheet.show(context);
      if (fromCamera == null || !context.mounted) return;
      // Either source sends the photo to Gemini: consent comes first.
      if (!await _ensureAiConsent(context) || !context.mounted) return;
      if (fromCamera) {
        await submitQuickEntryFromImage(context, fromCamera: true);
      } else {
        await _session.submitQuickEntryFromGallery(context);
      }
    } finally {
      resetParsingIfCurrent();
    }
  }

  /// Parses the photos Android kept from a pick the app was closed during
  /// (see [ReceiptImagePickerHelper.retrieveLostReceipts]).
  Future<void> recoverLostReceipt(BuildContext context) async {
    if (!_session.handler.parser.canUseAiSmartEntry) return;
    final images = await ReceiptImagePickerHelper.retrieveLostReceipts();
    if (images.isEmpty || !context.mounted || !_beginScan()) return;
    '[AI_PARSING] [GEMINI] ♻️ Recovered ${images.length} receipt photo(s) after a restart'
        .Log('QuickEntryInput');
    final (_, resetParsingIfCurrent) = _session.trackQuickEntryGeneration();
    try {
      await _session.resolvePickedReceipts(context, images);
    } finally {
      resetParsingIfCurrent();
    }
  }

  Future<bool> _ensureAiConsent(BuildContext context) async {
    final hasGeminiEnabled = await AiConsentSheet.ensure(
      context,
      _session.handler.parser.aiPreferences,
    );
    if (!hasGeminiEnabled) {
      '[AI_PARSING] [GEMINI] ⛔ AI data sharing not allowed | aborting scan'.Log(
        'QuickEntryInput',
      );
      _session.quickEntryErrorKey.value =
          PrjLocaleKeys.report_ai_advice_gemini_disabled;
    }
    return hasGeminiEnabled;
  }

  /// Picks one image and sends it, as is, to the cloud AI (no on-device OCR:
  /// receipt print is often too small or faded for OCR to be trustworthy).
  /// Called by [scanReceipt] with the lock held and consent given.
  Future<void> submitQuickEntryFromImage(
    BuildContext context, {
    required bool fromCamera,
  }) async {
    final (isCurrentGeneration, _) = _session.trackQuickEntryGeneration();

    '[AI_PARSING] [GEMINI] 📸 Image picker started for Gemini AI | fromCamera=$fromCamera'
        .Log('QuickEntryInput');
    final pickResult = await ReceiptImagePickerHelper.pickReceiptImage(
      fromCamera: fromCamera,
    );
    if (!isCurrentGeneration()) return;
    final picked = pickResult.image;
    if (picked == null) {
      '[AI_PARSING] [GEMINI] ❌ Image pick cancelled or failed | permissionDenied=${pickResult.permissionDenied} failed=${pickResult.failed}'
          .Log('QuickEntryInput');
      // A denied permission or an unreadable photo gets explicit feedback;
      // a plain cancel stays silent.
      if (pickResult.permissionDenied) {
        _session.quickEntryErrorKey.value =
            PrjLocaleKeys.quick_entry_photo_permission_denied;
      } else if (pickResult.failed) {
        _session.quickEntryErrorKey.value =
            PrjLocaleKeys.quick_entry_image_unreadable;
      }
      return;
    }

    if (!context.mounted) return;
    await _session.resolvePickedReceipts(context, [picked]);
  }

  Future<void> resolvePickedReceipt(
    BuildContext context,
    ReceiptImage picked,
  ) async {
    final (isCurrentGeneration, resetParsingIfCurrent) = _session
        .trackQuickEntryGeneration();
    final languageCode = el.EasyLocalization.of(context)?.locale.languageCode;

    '[AI_PARSING] [GEMINI] ☁️ Direct image sending to Gemini AI parsing (No OCR) | bytes=${picked.bytes.length} mimeType=${picked.mimeType} lang=$languageCode'
        .Log('QuickEntryInput');
    final cloud = await _session.runSmartEntry(
      input: SmartEntryImagesInput([
        (bytes: picked.bytes, mimeType: picked.mimeType),
      ]),
      local: const ParsedTransactionEntity(),
      languageCode: languageCode,
    );
    resetParsingIfCurrent();
    if (!isCurrentGeneration()) return;

    if (cloud.errorKey != null) {
      '[AI_PARSING] [GEMINI] ❌ Gemini AI parsing failed | errorKey=${cloud.errorKey}'
          .Log('QuickEntryInput');
      _session.quickEntryErrorKey.value = cloud.errorKey;
      return;
    }
    if (cloud.rows.isNotEmpty) {
      '[AI_PARSING] [GEMINI] ✅ Gemini AI parsing succeeded | rowsCount=${cloud.rows.length} rows=${cloud.rows.map((r) => r.toJson()).toList()}'
          .Log('QuickEntryInput');
      if (context.mounted) {
        await _session.presentQuickEntryPreview(context, cloud.rows);
      }
      return;
    }

    '[AI_PARSING] [GEMINI] ⚠️ Gemini AI parsing returned 0 rows'.Log(
      'QuickEntryInput',
    );
    _session.quickEntryErrorKey.value =
        PrjLocaleKeys.quick_entry_could_not_parse;
  }
}
