import 'dart:async';

import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../l10n/cc_mf_locale_keys.dart';
import '../../data/cc_assistant_image_picker.dart';
import '../../domain/cc_assistant_speech_locale.dart';
import '../pages/cc_assistant_composer_options.dart';
import '../pages/cc_assistant_draft.dart';
import 'cc_assistant_guided_composer.dart';
import 'cc_assistant_icon_button.dart';

class CcAssistantComposer extends StatefulWidget {
  const CcAssistantComposer({
    super.key,
    required this.text,
    required this.focus,
    required this.speech,
    required this.hasBusy,
    required this.onSend,
    this.options,
    this.stage,
  });

  final TextEditingController text;
  final FocusNode focus;
  final CcSpeechRecognizer speech;
  final bool hasBusy;
  final CcAssistantComposerOptions? options;
  final String? stage;
  final Future<bool> Function(String, CcAiImage?) onSend;

  @override
  State<CcAssistantComposer> createState() => _CcAssistantComposerState();
}

class _CcAssistantComposerState extends State<CcAssistantComposer> {
  final _images = CcAssistantImagePicker();
  CcAiImage? _attachment;
  bool _hasPicking = false;
  bool _hasSending = false;
  bool _hasStarting = false;
  bool _hasListening = false;
  bool _hasCancelled = false;

  bool get _hasLocked =>
      widget.hasBusy || _hasPicking || _hasSending || _hasStarting;

  @override
  void dispose() {
    _hasCancelled = true;
    if (_hasListening) unawaited(widget.speech.stopListening());
    super.dispose();
  }

  Future<void> _pick(bool hasCamera) async {
    setState(() => _hasPicking = true);
    try {
      final image = await _images.pick(fromCamera: hasCamera);
      if (mounted && image != null) setState(() => _attachment = image);
    } on Exception {
      if (mounted) _showError();
    } finally {
      if (mounted) setState(() => _hasPicking = false);
    }
  }

  Future<void> _dictate() async {
    if (_hasListening) {
      await widget.speech.stopListening();
      return;
    }
    if (widget.speech.hasListening) return _showError();
    final speech = widget.speech;
    final language = context.locale.languageCode;
    final prefix = widget.text.text.trimRight();
    setState(() => _hasStarting = true);
    try {
      if (!(await Permission.microphone.request()).isGranted) {
        if (mounted) _showError();
        return;
      }
      final locale = CcAssistantSpeechLocale.pick(
        available: await speech.localeIds(),
        languageCode: language,
      );
      if (!mounted) return;
      setState(() => _hasListening = true);
      final started = await speech.startListening(
        localeId: locale,
        listenFor: const Duration(seconds: 20),
        pauseFor: const Duration(seconds: 3),
        onResult: (words, _) {
          if (!mounted || !_hasListening || words.isEmpty) return;
          final value = prefix.isEmpty ? words : '$prefix $words';
          widget.text.value = TextEditingValue(
            text: value,
            selection: TextSelection.collapsed(offset: value.length),
          );
        },
        onListeningStopped: () {
          if (mounted) setState(() => _hasListening = false);
        },
      );
      if (_hasCancelled && started) await speech.stopListening();
      if (mounted && !started) {
        setState(() => _hasListening = false);
        _showError();
      }
    } finally {
      if (mounted) setState(() => _hasStarting = false);
    }
  }

  Future<void> _send() async {
    if (_hasLocked ||
        _hasListening ||
        widget.text.text.trim().isEmpty && _attachment == null)
      return;
    final original = widget.text.text;
    final attachment = _attachment;
    setState(() => _hasSending = true);
    try {
      if (await widget.onSend(original, attachment) && mounted) {
        widget.text.clear();
        setState(() => _attachment = null);
      }
    } finally {
      if (mounted) setState(() => _hasSending = false);
    }
  }

  void _showError() => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(el.tr(CcMfLocaleKeys.assistant_media_error))),
  );

  Future<void> _applySuggestion(CcAssistantDraftSuggestion suggestion) async {
    final original = widget.text.text;
    final updated = await suggestion.apply(context);
    if (!mounted ||
        updated == null ||
        _hasLocked ||
        widget.text.text != original)
      return;
    widget.text.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: updated.length),
    );
    widget.focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.options case final options?) {
      return ValueListenableBuilder(
        valueListenable: widget.text,
        builder: (context, value, _) {
          final draft = options.describeDraft(value.text);
          return CcAssistantGuidedComposer(
            options: options,
            editor: _buildTextField(context, minLines: 2),
            tools: [
              ..._mediaButtons(
                foreground: options.foreground,
                hasToolbar: true,
              ),
              _toolbarAction(options, draft, value.text),
            ],
            draft: draft,
            stage: widget.stage,
            attachment: _attachment == null ? null : _attachmentChip(context),
            onPick: _hasLocked || _hasListening ? null : _applySuggestion,
          );
        },
      );
    }
    final scheme = context.ccColorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_attachment != null) ...[
          _attachmentChip(context),
          const CcSpaceXS(),
        ],
        DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: context.brLg,
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: CcInputBarLayout(
            horizontalPadding: context.respPadding(CcPaddingParams.SPACE_MD),
            middle: _buildTextField(context),
            trailing: CcAssistantIconButton(
              icon: Icons.send_outlined,
              label: el.tr(CcMfLocaleKeys.assistant_send),
              onPressed: _hasLocked || _hasListening ? null : _send,
            ),
          ),
        ),
        const CcSpaceXS(),
        Wrap(children: _mediaButtons()),
      ],
    );
  }

  Widget _attachmentChip(BuildContext context) => InputChip(
    label: Text(el.tr(CcMfLocaleKeys.assistant_photo_added)),
    labelStyle: context.ccTextTheme.labelMedium,
    deleteIcon: const CcPackIcon(Icons.close_rounded),
    onDeleted: _hasLocked ? null : () => setState(() => _attachment = null),
  );

  Widget _toolbarAction(
    CcAssistantComposerOptions options,
    CcAssistantDraft draft,
    String text,
  ) {
    final hasStop = widget.hasBusy || _hasListening;
    final progress = draft.progress;
    final hasCompleteDraft =
        progress != null && progress.filled == progress.total;
    return CcAssistantIconButton(
      icon: hasStop ? Icons.stop_rounded : Icons.send_outlined,
      label: hasStop
          ? (_hasListening
                ? el.tr(CcMfLocaleKeys.assistant_stop)
                : options.stopLabel)
          : hasCompleteDraft
          ? options.confirmLabel
          : el.tr(CcMfLocaleKeys.assistant_send),
      foreground: options.foreground,
      background: options.foreground.withValues(alpha: 0.20),
      onPressed: hasStop
          ? (_hasListening ? _dictate : options.onStop)
          : _hasLocked || (text.trim().isEmpty && _attachment == null)
          ? null
          : _send,
    );
  }

  Widget _buildTextField(BuildContext context, {int minLines = 1}) {
    final textTheme = context.ccTextTheme;
    final scheme = context.ccColorScheme;
    return TextField(
      controller: widget.text,
      focusNode: widget.focus,
      enabled: !_hasLocked && !_hasListening,
      maxLines: widget.options == null ? 4 : minLines,
      minLines: minLines,
      maxLength: 1600,
      style: textTheme.bodyMedium?.copyWith(color: scheme.onSurface),
      decoration: InputDecoration(
        isCollapsed: true,
        contentPadding: EdgeInsets.symmetric(
          vertical: context.respPadding(CcPaddingParams.SPACE_MD),
        ),
        counterText: '',
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
        errorBorder: InputBorder.none,
        focusedErrorBorder: InputBorder.none,
        hintText: el.tr(CcMfLocaleKeys.assistant_input),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }

  List<Widget> _mediaButtons({Color? foreground, bool hasToolbar = false}) => [
    CcAssistantIconButton(
      icon: Icons.camera_alt_outlined,
      foreground: foreground,
      label: el.tr(CcMfLocaleKeys.assistant_camera),
      onPressed: _hasLocked || _hasListening ? null : () => _pick(true),
    ),
    CcAssistantIconButton(
      icon: Icons.photo_library_outlined,
      foreground: foreground,
      label: el.tr(CcMfLocaleKeys.assistant_gallery),
      onPressed: _hasLocked || _hasListening ? null : () => _pick(false),
    ),
    CcAssistantIconButton(
      icon: _hasListening && !hasToolbar
          ? Icons.close_rounded
          : Icons.mic_none_rounded,
      foreground: foreground,
      label: el.tr(
        _hasListening && !hasToolbar
            ? CcMfLocaleKeys.assistant_stop
            : CcMfLocaleKeys.assistant_mic,
      ),
      onPressed: _hasLocked || hasToolbar && _hasListening ? null : _dictate,
    ),
  ];
}
