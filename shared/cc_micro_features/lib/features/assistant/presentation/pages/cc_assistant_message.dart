import 'package:flutter/widgets.dart';

class CcAssistantMessage {
  const CcAssistantMessage(
    this.text, {
    this.hasUser = false,
    this.action,
    this.content,
    this.footer,
    this.widthFactor = 1,
  }) : assert(widthFactor > 0 && widthFactor <= 1);

  final String text;
  final bool hasUser;
  final Widget? content;
  final Widget? footer;
  final double widthFactor;
  final ({String label, VoidCallback onPressed})? action;
}
