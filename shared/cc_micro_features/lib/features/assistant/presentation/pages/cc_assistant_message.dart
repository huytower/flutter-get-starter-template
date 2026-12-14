import 'package:flutter/foundation.dart';

class CcAssistantMessage {
  const CcAssistantMessage(this.text, {this.hasUser = false, this.action});

  final String text;
  final bool hasUser;
  final ({String label, VoidCallback onPressed})? action;
}
