import 'dart:math' as math;

import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../../../../l10n/cc_mf_locale_keys.dart';
import '../widgets/cc_assistant_artwork.dart';
import '../widgets/cc_assistant_composer.dart';
import '../widgets/cc_assistant_guide_sheet.dart';
import '../widgets/cc_assistant_icon_button.dart';
import '../widgets/cc_assistant_message_bubble.dart';
import '../widgets/cc_assistant_suggestions.dart';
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
    this.onBack,
    this.artwork,
  });

  final String title;
  final String intro;
  final CcSpeechRecognizer speech;
  final CcAssistantViewState state;
  final Future<bool> Function(String, CcAiImage?) onSend;
  final VoidCallback? onRevisionPicked;
  final List<({String title, String example, IconData icon})> guides;
  final VoidCallback? onBack;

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
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.ccColorScheme.surface,
    appBar: AppBar(
      backgroundColor: context.ccColorScheme.surface,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      leading: CcAssistantIconButton(
        icon: Icons.arrow_back_ios_new_rounded,
        label: MaterialLocalizations.of(context).backButtonTooltip,
        onPressed: widget.onBack ?? () => Navigator.of(context).maybePop(),
      ),
      title: Text(
        widget.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.ccTextTheme.titleMedium,
      ),
      actions: [
        if (widget.guides.isNotEmpty)
          CcAssistantIconButton(
            icon: Icons.info_outline,
            label: el.tr(CcMfLocaleKeys.assistant_guide),
            onPressed: () => CcAssistantGuideSheet.show(context, widget.guides),
          ),
      ],
    ),
    body: CcGradientBackground.page(
      child: SafeArea(
        top: false,
        child: CcMaxWidth.content(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: context.respPadding(CcPaddingParams.SPACE_LG),
            ),
            child: _buildBody(context),
          ),
        ),
      ),
    ),
  );

  Widget _buildBody(BuildContext context) {
    final state = widget.state;
    final hasBusy = state.progress != null;
    return Column(
      children: [
        Expanded(child: _buildConversation()),
        if (!hasBusy && state.revisionSuggestions.isEmpty)
          CcAssistantSuggestions(suggestions: state.suggestions, onPick: _fill),
        const CcSpaceSM(),
        CcAssistantComposer(
          text: _text,
          focus: _focus,
          speech: widget.speech,
          hasBusy: hasBusy,
          onSend: widget.onSend,
        ),
      ],
    );
  }

  Widget _buildConversation() => LayoutBuilder(
    builder: (context, constraints) {
      final state = widget.state;
      final artwork = widget.artwork;
      final extent = math.min(
        context.respDim(220),
        math.min(constraints.maxWidth, constraints.maxHeight) * 0.64,
      );
      if (artwork != null &&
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
          if (artwork != null)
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
    return ListView(
      padding: EdgeInsets.only(
        top: context.respPadding(CcPaddingParams.SPACE_SM),
      ),
      controller: _scroll,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        if (state.messages.isEmpty)
          CcAssistantMessageBubble(message: CcAssistantMessage(widget.intro)),
        for (final message in state.messages)
          CcAssistantMessageBubble(message: message),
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
        if (state.progress case final stage?) _progress(context, stage),
        const CcSpaceSM(),
      ],
    );
  }

  Widget _progress(BuildContext context, String stage) => Semantics(
    liveRegion: true,
    child: Row(
      children: [
        SizedBox(
          width: context.respDim(40),
          height: context.respDim(32),
          child: Lottie.asset(
            CcAssistantGuideSheet.asset,
            package: CcAssistantGuideSheet.package,
            animate: !MediaQuery.disableAnimationsOf(context),
          ),
        ),
        const CcSpaceSM(),
        Flexible(child: CcFormLabel(text: stage)),
      ],
    ),
  );
}
