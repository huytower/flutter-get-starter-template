import 'dart:math' as math;

import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';

import '../../../../l10n/cc_mf_locale_keys.dart';
import '../widgets/cc_assistant_artwork.dart';
import '../widgets/cc_assistant_composer.dart';
import '../widgets/cc_assistant_floating_navigation.dart';
import '../widgets/cc_assistant_guide_sheet.dart';
import '../widgets/cc_assistant_icon_button.dart';
import '../widgets/cc_assistant_message_bubble.dart';
import '../widgets/cc_assistant_processing_message.dart';
import '../widgets/cc_assistant_suggestions.dart';
import 'cc_assistant_composer_options.dart';
import 'cc_assistant_message.dart';
import 'cc_assistant_view_state.dart';

/// A host-agnostic chat page. The host provides messages and actions and
/// decides how submitted input is interpreted. The composer owns its draft.
class CcAssistantPage extends StatefulWidget {
  const CcAssistantPage({
    super.key,
    required this.title,
    required this.intro,
    required this.speech,
    required this.state,
    required this.onSend,
    this.onRevisionPicked,
    this.guides = const [],
    this.guideIntro,
    this.onBack,
    this.artwork,
    this.hasFloatingNavigation = false,
    this.composerOptions,
  });

  final String title;
  final String intro;
  final CcSpeechRecognizer speech;
  final CcAssistantViewState state;
  final Future<bool> Function(String, CcAiImage?) onSend;
  final VoidCallback? onRevisionPicked;
  final List<({String title, String example, IconData icon})> guides;
  final Widget? guideIntro;
  final VoidCallback? onBack;
  final bool hasFloatingNavigation;
  final CcAssistantComposerOptions? composerOptions;

  /// Optional artwork supplied by the host for the welcome screen and chat.
  final ImageProvider<Object>? artwork;

  @override
  State<CcAssistantPage> createState() => _CcAssistantPageState();
}

class _CcAssistantPageState extends State<CcAssistantPage> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();

  @override
  void didUpdateWidget(CcAssistantPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previous = oldWidget.state;
    final next = widget.state;
    if (previous.messages.length != next.messages.length ||
        previous.progress != next.progress ||
        previous.revisionSuggestions.length !=
            next.revisionSuggestions.length ||
        previous.continueAction?.onPressed != next.continueAction?.onPressed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.hasClients) {
          _scroll.jumpTo(_scroll.position.maxScrollExtent);
        }
      });
    }
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _fill(String text) {
    _text.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    _focus.unfocus();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.ccColorScheme.surface,
    appBar: widget.hasFloatingNavigation ? null : _buildAppBar(context),
    body: CcGradientBackground.page(
      child: ColoredBox(
        color: widget.composerOptions == null
            ? Colors.transparent
            : Color.alphaBlend(
                context.ccColorScheme.primary.withValues(alpha: 0.12),
                context.ccColorScheme.surface,
              ),
        child: SafeArea(
          top: widget.hasFloatingNavigation,
          bottom: widget.composerOptions == null,
          child: CcMaxWidth.content(
            child: Padding(
              padding: widget.composerOptions != null
                  ? EdgeInsets.zero
                  : EdgeInsets.symmetric(
                      horizontal: context.respPadding(CcPaddingParams.SPACE_LG),
                    ),
              child: widget.hasFloatingNavigation
                  ? CcAssistantFloatingNavigation(
                      title: widget.title,
                      back: _buildBack(context),
                      info: widget.guides.isEmpty && widget.guideIntro == null
                          ? null
                          : _buildInfo(context),
                      child: _buildBody(context),
                    )
                  : _buildBody(context),
            ),
          ),
        ),
      ),
    ),
  );

  PreferredSizeWidget _buildAppBar(BuildContext context) => AppBar(
    backgroundColor: context.ccColorScheme.surface,
    surfaceTintColor: Colors.transparent,
    automaticallyImplyLeading: false,
    leading: _buildBack(context),
    title: Text(
      widget.title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: context.ccTextTheme.titleMedium,
    ),
    actions: [
      if (widget.guides.isNotEmpty || widget.guideIntro != null)
        _buildInfo(context),
    ],
  );

  Widget _buildBack(BuildContext context) => CcAssistantIconButton(
    icon: Icons.arrow_back_ios_new_rounded,
    label: MaterialLocalizations.of(context).backButtonTooltip,
    onPressed: widget.onBack ?? () => Navigator.of(context).maybePop(),
  );

  Widget _buildInfo(BuildContext context) => CcAssistantIconButton(
    icon: Icons.info_outline,
    label: el.tr(CcMfLocaleKeys.assistant_guide),
    onPressed: () => CcAssistantGuideSheet.show(
      context,
      widget.guides,
      intro: widget.guideIntro,
    ),
  );

  Widget _buildBody(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final state = widget.state;
      final options = widget.composerOptions;
      final hasBusy = state.progress != null;
      return Column(
        children: [
          Expanded(child: _buildConversation()),
          if (options == null && !hasBusy && state.revisionSuggestions.isEmpty)
            CcAssistantSuggestions(
              suggestions: state.suggestions,
              onPick: _fill,
            ),
          const CcSpaceSM(),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: constraints.maxHeight * 0.82,
            ),
            child: SingleChildScrollView(
              child: CcAssistantComposer(
                text: _text,
                focus: _focus,
                speech: widget.speech,
                hasBusy: hasBusy,
                onSend: widget.onSend,
                options: options,
                stage: state.progress,
              ),
            ),
          ),
        ],
      );
    },
  );

  Widget _buildConversation() => LayoutBuilder(
    builder: (context, constraints) {
      final state = widget.state;
      final artwork = widget.artwork;
      final extent = math.min(
        context.respDim(220),
        math.min(constraints.maxWidth, constraints.maxHeight) * 0.64,
      );
      if (widget.composerOptions == null &&
          artwork != null &&
          state.messages.isEmpty &&
          state.progress == null &&
          state.revisionSuggestions.isEmpty &&
          state.retryAction == null &&
          state.continueAction == null) {
        return CustomScrollView(
          controller: _scroll,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CcAssistantArtwork(image: artwork, extent: extent),
                    const CcSpaceMD(),
                    Text(
                      widget.intro,
                      textAlign: TextAlign.center,
                      style: context.ccTextTheme.bodyMedium?.copyWith(
                        color: context.ccColorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      }
      return Stack(
        fit: StackFit.expand,
        children: [
          if (artwork != null && widget.composerOptions == null)
            Align(
              alignment: Alignment.center,
              child: CcAssistantArtwork(
                image: artwork,
                extent: extent,
                hasWatermark: true,
              ),
            ),
          _buildMessages(context, state),
        ],
      );
    },
  );

  Widget _buildMessages(BuildContext context, CcAssistantViewState state) {
    final hasGuidedComposer = widget.composerOptions != null;
    Widget bubble(CcAssistantMessage message) => CcAssistantMessageBubble(
      message: message,
      hasConversationStyle: hasGuidedComposer,
    );

    return ListView(
      padding: EdgeInsets.only(
        left: hasGuidedComposer
            ? context.respPadding(CcPaddingParams.SPACE_SM)
            : 0,
        right: hasGuidedComposer
            ? context.respPadding(CcPaddingParams.SPACE_SM)
            : 0,
        top:
            context.respPadding(CcPaddingParams.SPACE_SM) +
            (widget.hasFloatingNavigation
                ? kMinInteractiveDimension +
                      context.respPadding(CcPaddingParams.SPACE_SM) * 2
                : 0),
      ),
      controller: _scroll,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        if (state.messages.isEmpty || hasGuidedComposer)
          bubble(CcAssistantMessage(widget.intro)),
        for (final message in state.messages) bubble(message),
        CcAssistantSuggestions(
          suggestions: state.revisionSuggestions,
          onPick: (value) {
            widget.onRevisionPicked?.call();
            _fill(value);
          },
        ),
        if (state.continueAction case final action?)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton(
              onPressed: action.onPressed,
              child: Text(action.label),
            ),
          ),
        if (state.retryAction case final action?)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: action.onPressed,
              child: Text(action.label),
            ),
          ),
        if (state.progress case final stage?)
          CcAssistantProcessingMessage(
            stage: stage,
            colors: widget.composerOptions?.gradient.colors,
          ),
        const CcSpaceSM(),
      ],
    );
  }
}
