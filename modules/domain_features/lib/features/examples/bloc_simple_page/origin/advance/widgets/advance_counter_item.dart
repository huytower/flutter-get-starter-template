import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

import '../advance_bloc.dart';
import '../advance_bloc_event.dart';

/// Counter item widget for advance bloc page
class AdvanceCounterItem extends StatelessWidget {
  final AdvanceBloc bloc;

  const AdvanceCounterItem({super.key, required this.bloc});

  @override
  Widget build(BuildContext context) {
    return CcCard(
      height: 100,
      width: double.infinity,
      backgroundColor: context.ccColorScheme.surfaceContainerHighest,
      hasShadow: false,
      child: CcInteractionWrapper(
        onTap: () {
          'DebounceWidget'.Log();
        },
        useDebounce: true,
        hasBouncing: true,
        child: CcCloseButton(
          onTap: () {
            'CloseButtonWidget() :'.Log();
            bloc.add(IncreaseEvent());
          },
          icon: CcPackIcon(
            Icons.access_alarm,
            color: context.ccColorScheme.onSurface,
            size: context.respIconSize(baseSize: 80.0),
          ),
          width: 120,
          backgroundColor: context.ccColorScheme.primary,
        ),
      ),
    );
  }
}
