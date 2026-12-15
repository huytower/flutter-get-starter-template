import 'package:flutter/widgets.dart';

class CcAssistantMessage {
  const CcAssistantMessage(
    this.text, {
    this.hasUser = false,
    this.action,
    this.content,
  });

  final String text;
  final bool hasUser;
  final Widget? content;
  final ({String label, VoidCallback onPressed})? action;
}
