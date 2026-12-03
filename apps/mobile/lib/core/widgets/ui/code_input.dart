import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/tokens.dart';
import '../../utils/focus.dart';

/// One-time code entry: [length] boxes over a single hidden field, so paste,
/// SMS autofill, auto-advance and backspace all behave like one text field.
class CodeInput extends StatefulWidget {
  const CodeInput({
    super.key,
    this.length = 6,
    this.controller,
    this.onChanged,
    this.onCompleted,
    this.error,
    this.autofocus = true,
    this.enabled = true,
  });

  final int length;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;

  /// Called once each time all boxes become filled.
  final ValueChanged<String>? onCompleted;

  /// Shown under the boxes; also turns their borders red.
  final String? error;
  final bool autofocus;
  final bool enabled;

  @override
  State<CodeInput> createState() => _CodeInputState();
}

class _CodeInputState extends State<CodeInput> {
  TextEditingController? _own;
  final _focus = FocusNode();
  String _completed = '';

  TextEditingController get _controller => widget.controller ?? _own!;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) _own = TextEditingController();
    _controller.addListener(_onText);
    _focus.addListener(_rebuild);
  }

  @override
  void didUpdateWidget(CodeInput old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      (old.controller ?? _own)?.removeListener(_onText);
      if (widget.controller == null) _own ??= TextEditingController();
      _controller.addListener(_onText);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onText);
    _own?.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _rebuild() => setState(() {});

  void _onText() {
    final text = _controller.text;
    final end = TextSelection.collapsed(offset: text.length);
    if (_controller.selection != end) _controller.selection = end;
    setState(() {});
    if (text.length == widget.length) {
      if (_completed != text) {
        _completed = text;
        widget.onCompleted?.call(text);
      }
    } else {
      _completed = '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = _controller.text;
    final active = _focus.hasFocus
        ? text.length.clamp(0, widget.length - 1)
        : -1;
    final hasError = widget.error != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: AppSize.control,
          child: Stack(
            children: [
              Row(
                children: [
                  for (var i = 0; i < widget.length; i++) ...[
                    if (i > 0) const SizedBox(width: AppSpace.s8),
                    Expanded(
                      child: AnimatedContainer(
                        key: Key('code-box-$i'),
                        duration: AppMotion.fast3,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(AppRadius.input),
                          border: Border.all(
                            color: hasError
                                ? c.fgNegative
                                : i == active
                                ? c.linePrimary
                                : c.lineHeavy,
                            width: i == active
                                ? AppSize.focusBorderWidth
                                : AppSize.borderWidth,
                          ),
                        ),
                        child: Text(
                          i < text.length ? text[i] : '',
                          style: AppText.money(
                            AppText.title2,
                          ).copyWith(color: c.fg),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              Positioned.fill(
                child: Opacity(
                  opacity: 0,
                  child: TextField(
                    onTapOutside: unfocusOnTapOutside,
                    controller: _controller,
                    focusNode: _focus,
                    autofocus: widget.autofocus,
                    enabled: widget.enabled,
                    showCursor: false,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(widget.length),
                    ],
                    onChanged: widget.onChanged,
                    style: const TextStyle(color: Colors.transparent),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      counterText: '',
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: AppSpace.s8),
          Text(
            widget.error!,
            style: AppText.label2.copyWith(color: c.fgNegative),
          ),
        ],
      ],
    );
  }
}
