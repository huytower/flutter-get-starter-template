import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/presentation/helper/quick_amount_values.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:message/export_message.dart';

/// The app's money keypad: `CcKeypadPanel` with the app's translations and
/// quick amounts labelled in the primary currency (Momo style chips above the
/// keys).
///
/// While it is on screen it also listens to the hardware keyboard, so every
/// screen that uses it accepts typed amounts: digits (main row and numpad) add
/// to the amount, Backspace / Delete remove the last digit and Enter / Escape
/// close the keypad. Nothing else is handled, so shortcuts keep working.
///
/// It listens through [HardwareKeyboard] rather than the focus tree: the pages
/// around it keep clearing focus (tap on the body, closing the system
/// keyboard), which would silently cut a focus-based listener off.
class MoneyKeypadPanel extends StatefulWidget {
  const MoneyKeypadPanel({
    super.key,
    required this.onKeyPress,
    required this.onDelete,
    required this.onClear,
    this.onCopy,
    this.suggestions = const [],
    this.onSuggestion,
    required this.onDone,
    required this.activeColor,
  });

  final ValueChanged<String> onKeyPress;
  final VoidCallback onDelete;
  final VoidCallback onClear;
  final VoidCallback? onCopy;

  /// Quick-amount suggestions; tapping one fires [onSuggestion].
  final List<int> suggestions;
  final ValueChanged<int>? onSuggestion;

  final VoidCallback onDone;
  final Color activeColor;

  @override
  State<MoneyKeypadPanel> createState() => _MoneyKeypadPanelState();
}

class _MoneyKeypadPanelState extends State<MoneyKeypadPanel> {
  static final _digitKeys = <LogicalKeyboardKey, String>{
    LogicalKeyboardKey.digit0: '0',
    LogicalKeyboardKey.digit1: '1',
    LogicalKeyboardKey.digit2: '2',
    LogicalKeyboardKey.digit3: '3',
    LogicalKeyboardKey.digit4: '4',
    LogicalKeyboardKey.digit5: '5',
    LogicalKeyboardKey.digit6: '6',
    LogicalKeyboardKey.digit7: '7',
    LogicalKeyboardKey.digit8: '8',
    LogicalKeyboardKey.digit9: '9',
    LogicalKeyboardKey.numpad0: '0',
    LogicalKeyboardKey.numpad1: '1',
    LogicalKeyboardKey.numpad2: '2',
    LogicalKeyboardKey.numpad3: '3',
    LogicalKeyboardKey.numpad4: '4',
    LogicalKeyboardKey.numpad5: '5',
    LogicalKeyboardKey.numpad6: '6',
    LogicalKeyboardKey.numpad7: '7',
    LogicalKeyboardKey.numpad8: '8',
    LogicalKeyboardKey.numpad9: '9',
  };

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKeyEvent);
    'MoneyKeypadPanel: listening to the hardware keyboard'.Log();
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKeyEvent);
    'MoneyKeypadPanel: stopped listening to the hardware keyboard'.Log();
    super.dispose();
  }

  bool _onKeyEvent(KeyEvent event) {
    if (event is KeyUpEvent) return false;

    final key = event.logicalKey;
    'MoneyKeypadPanel key: ${key.keyLabel} (id ${key.keyId}) '
            'char=${event.character} type=${event.runtimeType}'
        .Log();

    // Only the screen on top reacts (a sheet over a page, two keypads).
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) {
      'MoneyKeypadPanel: ignored, not the current route'.Log();
      return false;
    }
    // A focused text field (name, note) keeps its own typing.
    final focused = FocusManager.instance.primaryFocus?.context;
    if (focused != null &&
        (focused.widget is EditableText ||
            focused.findAncestorWidgetOfExactType<EditableText>() != null)) {
      'MoneyKeypadPanel: ignored, a text field has the focus'.Log();
      return false;
    }
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isControlPressed ||
        keyboard.isMetaPressed ||
        keyboard.isAltPressed) {
      return false;
    }

    final digit = _digitKeys[key];
    if (digit != null) {
      widget.onKeyPress(digit);
      return true;
    }
    if (key == LogicalKeyboardKey.backspace ||
        key == LogicalKeyboardKey.delete) {
      widget.onDelete();
      return true;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.escape) {
      widget.onDone();
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    // Runs the full width: the cover's status column sits above the keys.
    return CcContentInset(
      endExtra: 0,
      child: CcKeypadPanel<int>(
        onKeyPress: widget.onKeyPress,
        onDelete: widget.onDelete,
        onClear: widget.onClear,
        onCopy: widget.onCopy,
        onDone: widget.onDone,
        activeColor: widget.activeColor,
        labels: CcKeypadLabels(
          clear: el.tr(PrjLocaleKeys.common_clear),
          copy: el.tr(PrjLocaleKeys.common_copy),
          done: el.tr(PrjLocaleKeys.common_done),
        ),
        suggestions: QuickAmountValues.from(widget.suggestions),
        onSuggestion: widget.onSuggestion,
      ),
    );
  }
}
