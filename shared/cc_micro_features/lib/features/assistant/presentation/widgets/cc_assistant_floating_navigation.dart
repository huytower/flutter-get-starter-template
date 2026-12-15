import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

class CcAssistantFloatingNavigation extends StatelessWidget {
  const CcAssistantFloatingNavigation({
    super.key,
    required this.title,
    required this.back,
    required this.child,
    this.info,
  });

  final String title;
  final Widget back;
  final Widget child;
  final Widget? info;

  @override
  Widget build(BuildContext context) {
    final inset = context.respPadding(CcPaddingParams.SPACE_SM);
    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      namesRoute: true,
      label: title,
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsets.only(top: kMinInteractiveDimension + inset * 2),
            child: child,
          ),
          PositionedDirectional(
            top: inset,
            start: 0,
            child: _button(context, back),
          ),
          if (info case final button?)
            PositionedDirectional(
              top: inset,
              end: 0,
              child: _button(context, button),
            ),
        ],
      ),
    );
  }

  Widget _button(BuildContext context, Widget button) => DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: context.ccColorScheme.surface,
      boxShadow: context.softShadow,
    ),
    child: Material(type: MaterialType.transparency, child: button),
  );
}
