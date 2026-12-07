import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

/// Text-color severity tier for the over-limit counter snackbar:
/// 1–5 lần → green, 6–10 lần → amber, 11+ lần → red (uncapped).
Color budgetOverLimitColor(int count, BuildContext context) {
  final status = context.ccStatusColors;
  if (count <= 5) return status.success;
  if (count <= 10) return status.warning;
  return context.ccColorScheme.error;
}
