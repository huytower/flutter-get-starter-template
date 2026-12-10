import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class PhoneOtpInput extends StatefulWidget {
  const PhoneOtpInput({
    super.key,
    required this.controller,
    this.length = 6,
    this.onCompleted,
  });

  final TextEditingController controller;
  final int length;
  final ValueChanged<String>? onCompleted;

  @override
  State<PhoneOtpInput> createState() => _PhoneOtpInputState();
}

class _PhoneOtpInputState extends State<PhoneOtpInput> {
  /// Space around each box (4 on each side).
  static const double _boxGap = 8;

  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Hidden TextField to capture input
        Opacity(
          opacity: 0,
          child: SizedBox(
            height: 0,
            width: 0,
            child: TextField(
              controller: widget.controller,
              focusNode: _focusNode,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(widget.length),
              ],
              autofocus: true,
              onChanged: (value) {
                if (value.length == widget.length) {
                  widget.onCompleted?.call(value);
                }
              },
            ),
          ),
        ),
        // Visual representation of the OTP boxes
        GestureDetector(
          onTap: () {
            _focusNode.requestFocus();
          },
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: widget.controller,
            builder: (context, value, child) {
              // Boxes shrink to fit a narrow card (a flip phone cover).
              return LayoutBuilder(
                builder: (context, constraints) {
                  final fitted =
                      (constraints.maxWidth - widget.length * _boxGap) /
                      widget.length;
                  final boxWidth = fitted < context.respDim(27)
                      ? fitted
                      : context.respDim(27);
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(widget.length, (index) {
                      final char = value.text.length > index
                          ? value.text[index]
                          : '';
                      final hasFocused =
                          value.text.length == index ||
                          (value.text.length == widget.length &&
                              index == widget.length - 1);

                      return Container(
                        width: boxWidth,
                        height: context.respDim(32),
                        margin: const EdgeInsets.symmetric(
                          horizontal: _boxGap / 2,
                        ),
                        decoration: BoxDecoration(
                          color: context.ccColorScheme.surface,
                          borderRadius: context.brInput,
                          border: Border.all(
                            color: hasFocused
                                ? context.ccColorScheme.primary
                                : context.ccColorScheme.outline.withAlpha(70),
                            width: hasFocused ? 2 : 0.5,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: CcText(
                          char,
                          align: Alignment.center,
                          textAlign: TextAlign.center,
                          textStyle: context.ccTextTheme.titleLarge?.copyWith(
                            fontWeight: CcTypographyParams.bold,
                            color: context.ccColorScheme.onSurface,
                          ),
                        ),
                      );
                    }),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
