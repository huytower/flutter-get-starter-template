import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:cc_bridge/export_cc_bridge.dart' show SessionContract, getIt;
import 'package:cc_micro_features/export_micro_features.dart'
    show
        CcAssistantComposerOptions,
        CcAssistantMessage,
        CcAssistantPage,
        CcAssistantViewState,
        CcMfLocaleKeys;
import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

import '../../../../core/constant/currency_catalog.dart';
import '../../../../core/constant/currency_constants.dart';
import '../../../../core/currency/money_formatter.dart';
import '../../../../core/navigation/domain_router.gr.dart';
import '../../../profile/domain/usecases/get_profile_settings_usecase.dart';
import '../../../profile/presentation/widgets/ai_consent_sheet.dart';
import '../../../transaction/domain/usecases/create_wallet_transfer_usecase.dart';
import '../../domain/entities/assistant_operation.dart';
import '../../domain/usecases/assistant_ledger.dart';
import '../../domain/usecases/interpret_assistant_request_usecase.dart';
import '../../domain/usecases/load_assistant_catalog_usecase.dart';
import '../helper/assistant_operation_style.dart';
import '../state/assistant_conversation.dart';
import '../state/assistant_save_effects.dart';
import '../widgets/assistant_duplicate_actions.dart';
import '../widgets/assistant_verified_result.dart';
import '../widgets/financial_assistant_draft_suggestions.dart';
import '../widgets/financial_assistant_lookup_suggestions.dart';
import '../widgets/financial_assistant_transfer_sheet.dart';

@RoutePage()
class FinancialAssistantPage extends StatefulWidget {
  const FinancialAssistantPage({super.key});

  @override
  State<FinancialAssistantPage> createState() => _FinancialAssistantPageState();
}

class _FinancialAssistantPageState extends State<FinancialAssistantPage> {
  late final _interpret = getIt<InterpretAssistantRequestUseCase>();
  late final _speech = getIt<CcSpeechRecognizer>();
  late final _session = getIt<SessionContract>();
  late final _savedEffects = getIt<AssistantSaveEffects>();
  late final _chat = AssistantConversation(
    _interpret,
    getIt<LoadAssistantCatalogUseCase>(),
    getIt<AssistantLedger>(),
    _session,
  );
  String? _lastSavedId;
  (String?, int?)? _amountProfile;
  static const _templates = [
    (PrjLocaleKeys.assistant_expense, PrjLocaleKeys.assistant_expense_template),
    (PrjLocaleKeys.assistant_income, PrjLocaleKeys.assistant_income_template),
    (PrjLocaleKeys.assistant_lookup, PrjLocaleKeys.assistant_lookup_template),
  ];
  @override
  void initState() {
    super.initState();
    _chat.addListener(_afterSave);
    unawaited(_loadAmountProfile());
  }

  Future<void> _loadAmountProfile() async {
    final account = _session.currentUser?.id;
    final settings = await getIt<GetProfileSettingsUseCase>()();
    if (!mounted || account != _session.currentUser?.id) return;
    setState(() => _amountProfile = (account, settings.birthYear));
  }

  void _afterSave() {
    final saved = _chat.lastSaved;
    if (saved != null && saved.id != _lastSavedId) {
      _lastSavedId = saved.id;
      unawaited(_savedEffects(saved));
    }
  }

  @override
  void dispose() {
    _chat.removeListener(_afterSave);
    _chat.dispose();
    super.dispose();
  }

  Future<bool> _send(String text, CcAiImage? image) async {
    final lookup = FinancialAssistantLookupSuggestions(_chat.draftCatalog);
    if (lookup.accepts(text) &&
        (lookup.describe(text).progress?.filled ?? 0) < 3)
      return false;
    final userId = _session.currentUser?.id;
    if (!await AiConsentSheet.ensure(context, _interpret.preferences) ||
        !mounted ||
        _session.currentUser?.id != userId) {
      return false;
    }
    final language = context.locale.languageCode;
    return _chat.submitDraft(text, language, image: image);
  }

  List<({String label, String prompt})> _localize(
    List<(String, String)> choices,
  ) => [
    for (final (label, prompt) in choices)
      (label: el.tr(label), prompt: el.tr(prompt)),
  ];

  String _guideExample(String key) {
    final currency = CurrencyCatalog.getDefinition(
      CurrencyConstants.currentPrimaryCurrency,
    );
    return el.tr(
      key,
      namedArgs: {
        'amount': MoneyFormatter.formatWithSymbol(
          currency.sampleAmount,
          currencyCode: currency.code,
        ),
        'wallet': el.tr(PrjLocaleKeys.wallet_cash),
      },
    );
  }

  CcAssistantComposerOptions _composerOptions(BuildContext context) {
    final suggestions = FinancialAssistantDraftSuggestions(
      _chat.draftCatalog,
      [
        ..._localize(_templates),
        for (final type in AssistantOperation.assets)
          (
            label: AssistantOperation.label(type),
            prompt: '${AssistantOperation.label(type)} ',
          ),
      ],
      birthYear: _amountProfile?.$1 == _session.currentUser?.id
          ? _amountProfile?.$2
          : null,
      operationColor: context.assistantOperationColor,
      onTransfer: _openTransfer,
    );
    final hasDark = Theme.of(context).brightness == Brightness.dark;
    return CcAssistantComposerOptions(
      gradient: LinearGradient(
        colors: [
          for (final color in const [
            PrjColors.assistantComposerStart,
            PrjColors.assistantComposerMiddle,
            PrjColors.assistantComposerEnd,
          ])
            hasDark
                ? Color.lerp(color, PrjColors.darkBackground, 0.38)!
                : color,
        ],
      ),
      foreground: PrjColors.onAssistantComposer,
      describeDraft: suggestions.describe,
      confirmLabel: el.tr(PrjLocaleKeys.assistant_confirm_record),
      stopLabel: el.tr(PrjLocaleKeys.assistant_stop_request),
      onStop: _chat.canStop ? _chat.stop : null,
      hasImageInput: false,
      suggestionColor: (label) {
        for (final type in AssistantOperation.assets) {
          if (label == AssistantOperation.label(type))
            return context.assistantOperationColor(type);
        }
        return label == el.tr(PrjLocaleKeys.assistant_expense)
            ? context.expenseAccent
            : label == el.tr(PrjLocaleKeys.assistant_income)
            ? context.incomeAccent
            : null;
      },
    );
  }

  Future<void> _openTransfer(BuildContext context) async {
    await FinancialAssistantTransferSheet.show(
      context,
      wallets: _chat.draftCatalog.wallets,
      transfer: getIt<CreateWalletTransferUseCase>(),
    );
    if (mounted) await _chat.refreshCatalog();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _chat,
    builder: (context, _) => CcAssistantPage(
      key: ValueKey(_session.currentUser?.id),
      title: el.tr(PrjLocaleKeys.assistant_title),
      hasFloatingNavigation: true,
      composerOptions: _composerOptions(context),
      intro: el.tr(PrjLocaleKeys.assistant_intro),
      artwork: context.assistantArtwork,
      speech: _speech,
      onSend: _send,
      onBack: () => context.router.maybePop(),
      onRevisionPicked: _chat.dismissSuggestions,
      guideIntro: Lottie.asset(
        'assets/lottie/assistant_income_guide.json',
        fit: BoxFit.contain,
        animate: !MediaQuery.disableAnimationsOf(context),
      ),
      guidePages: {
        2: Lottie.asset(
          'assets/lottie/assistant_lookup_guide.json',
          fit: BoxFit.contain,
          animate: !MediaQuery.disableAnimationsOf(context),
        ),
      },
      guides: [
        (
          title: el.tr(CcMfLocaleKeys.assistant_mic),
          example: _guideExample(PrjLocaleKeys.assistant_example_income),
          icon: Icons.mic_none_rounded,
        ),
        (
          title: el.tr(PrjLocaleKeys.assistant_lookup),
          example: _guideExample(PrjLocaleKeys.assistant_example_lookup),
          icon: Icons.receipt_long_outlined,
        ),
      ],
      state: CcAssistantViewState(
        messages: [
          for (final message in _chat.messages)
            CcAssistantMessage(
              message.text,
              hasUser: message.hasUser,
              widthFactor: message.transaction == null ? 1 : 0.924,
              footer: message.hasDuplicate
                  ? AssistantDuplicateActions(
                      onRecord: _chat.hasBusy ? null : _chat.continueRecording,
                      onCancel: _chat.hasBusy ? null : _chat.cancelDuplicate,
                    )
                  : null,
              content: switch ((
                message.transaction,
                message.verifiedWalletName,
              )) {
                (final transaction?, final walletName?) =>
                  AssistantVerifiedResult(
                    transaction: transaction,
                    walletName: walletName,
                    assetName: message.verifiedAssetName,
                    hasDuplicate: message.hasDuplicate,
                    onView: () => context.router.push(
                      ReportDailyDetailRoute(
                        focusTransactionId: transaction.id,
                        focusDate: transaction.date,
                      ),
                    ),
                  ),
                _ => null,
              },
              action: switch ((
                message.transaction,
                message.verifiedWalletName,
              )) {
                (final transaction?, null) => (
                  label: el.tr(PrjLocaleKeys.assistant_view),
                  onPressed: () => context.router.push(
                    ReportDailyDetailRoute(
                      focusTransactionId: transaction.id,
                      focusDate: transaction.date,
                    ),
                  ),
                ),
                _ => null,
              },
            ),
        ],
        suggestions: _localize(_templates),
        progress: _chat.progress == null ? null : el.tr(_chat.progress!),
        retryAction: _chat.canRetry
            ? (
                label: el.tr(PrjLocaleKeys.assistant_retry),
                onPressed: _chat.hasBusy ? null : _chat.retry,
              )
            : null,
      ),
    ),
  );
}
