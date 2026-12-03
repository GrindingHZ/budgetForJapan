import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/tokens.dart';
import '../../utils/focus.dart';

/// Text field with its label above, 1-px border (2-px primary when focused)
/// and helper or error text below.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    this.label,
    this.controller,
    this.focusNode,
    this.hint,
    this.helper,
    this.helperPositive = false,
    this.error,
    this.prefix,
    this.suffix,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.autofillHints,
    this.obscureText = false,
    this.autofocus = false,
    this.enabled = true,
    this.maxLines = 1,
    this.onChanged,
    this.onSubmitted,
  });

  final String? label;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hint;
  final String? helper;

  /// Shows [helper] in the positive colour ("Available").
  final bool helperPositive;

  /// Replaces [helper] and turns the border red.
  final String? error;

  /// Leading widget inside the field, e.g. an icon or "RM".
  final Widget? prefix;
  final Widget? suffix;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final bool obscureText;
  final bool autofocus;
  final bool enabled;
  final int maxLines;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget? slot(Widget? w, EdgeInsets padding) => w == null
        ? null
        : Padding(
            padding: padding,
            child: IconTheme.merge(
              data: IconThemeData(color: c.fgMuted, size: AppSize.iconM),
              child: DefaultTextStyle.merge(
                style: AppText.body.copyWith(color: c.fgMuted),
                child: w,
              ),
            ),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Text(label!, style: AppText.label1.copyWith(color: c.fg)),
          const SizedBox(height: AppSpace.s8),
        ],
        TextField(
          onTapOutside: unfocusOnTapOutside,
          controller: controller,
          focusNode: focusNode,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          inputFormatters: inputFormatters,
          autofillHints: autofillHints,
          obscureText: obscureText,
          autofocus: autofocus,
          enabled: enabled,
          maxLines: maxLines,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          style: AppText.body.copyWith(color: c.fg),
          decoration: InputDecoration(
            hintText: hint,
            helperText: helper,
            helperStyle: helperPositive
                ? Theme.of(context).inputDecorationTheme.helperStyle?.copyWith(
                        color: c.fgPositive,
                      ) ??
                      AppText.caption.copyWith(color: c.fgPositive)
                : null,
            helperMaxLines: 3,
            errorText: error,
            errorMaxLines: 3,
            prefixIcon: slot(
              prefix,
              const EdgeInsets.only(left: AppSpace.s16, right: AppSpace.s8),
            ),
            prefixIconConstraints: const BoxConstraints(),
            suffixIcon: slot(
              suffix,
              const EdgeInsets.only(left: AppSpace.s8, right: AppSpace.s12),
            ),
            suffixIconConstraints: const BoxConstraints(),
          ),
        ),
      ],
    );
  }
}
