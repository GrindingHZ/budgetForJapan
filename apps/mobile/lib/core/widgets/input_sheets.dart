import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import '../theme/tokens.dart';
import '../utils/money.dart';
import '../utils/periods.dart';
import 'ui/ui.dart';

/// Small edit sheets shared by Check payments, Payment and Add payment (BR-CHK-03).
abstract final class InputSheets {
  /// A text field sheet. Returns the text, or null when cancelled.
  static Future<String?> text(
    BuildContext context, {
    required String title,
    String initial = '',
    String? hint,
    int maxLength = 120,
  }) => showAppBottomSheet<String>(
    context: context,
    title: title,
    builder: (_) =>
        _TextSheet(initial: initial, hint: hint, maxLength: maxLength),
  );

  /// An amount sheet. Returns a positive amount, or null when cancelled.
  static Future<Decimal?> amount(
    BuildContext context, {
    required Decimal initial,
  }) => showAppBottomSheet<Decimal>(
    context: context,
    title: context.l10n.fieldAmount,
    builder: (_) => _AmountSheet(initial: initial),
  );

  /// Date then time pickers in MYT. Returns ms since 1970 UTC, or null.
  static Future<int?> dateTime(
    BuildContext context, {
    required int initialMs,
  }) async {
    final wall = Myt.wallOfMs(initialMs);
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime(wall.year, wall.month, wall.day),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null || !context.mounted) return null;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: wall.hour, minute: wall.minute),
    );
    if (time == null) return null;
    return Myt.instant(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    ).millisecondsSinceEpoch;
  }
}

class _TextSheet extends StatefulWidget {
  const _TextSheet({
    required this.initial,
    required this.hint,
    required this.maxLength,
  });

  final String initial;
  final String? hint;
  final int maxLength;

  @override
  State<_TextSheet> createState() => _TextSheetState();
}

class _TextSheetState extends State<_TextSheet> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _SheetFrame(
    onSave: () => Navigator.of(context).pop(_controller.text.trim()),
    child: AppTextField(
      key: const Key('sheet-text'),
      controller: _controller,
      autofocus: true,
      hint: widget.hint,
      inputFormatters: [LengthLimitingTextInputFormatter(widget.maxLength)],
      textInputAction: TextInputAction.done,
      onSubmitted: (v) => Navigator.of(context).pop(v.trim()),
    ),
  );
}

class _AmountSheet extends StatefulWidget {
  const _AmountSheet({required this.initial});

  final Decimal initial;

  @override
  State<_AmountSheet> createState() => _AmountSheetState();
}

class _AmountSheetState extends State<_AmountSheet> {
  late final _controller = TextEditingController(
    text: Money.plain(widget.initial),
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final v = Money.parse(_controller.text);
    if (v == null || v <= Decimal.zero) {
      setState(() => _error = context.l10n.invalidAmount);
      return;
    }
    Navigator.of(context).pop(v);
  }

  @override
  Widget build(BuildContext context) => _SheetFrame(
    onSave: _save,
    child: AppTextField(
      key: const Key('sheet-amount'),
      controller: _controller,
      autofocus: true,
      prefix: const Text('RM'),
      error: _error,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      textInputAction: TextInputAction.done,
      onChanged: (_) {
        if (_error != null) setState(() => _error = null);
      },
      onSubmitted: (_) => _save(),
    ),
  );
}

/// The field, then a full-width Save pill.
class _SheetFrame extends StatelessWidget {
  const _SheetFrame({required this.child, required this.onSave});

  final Widget child;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        child,
        const SizedBox(height: AppSpace.s24),
        PrimaryButton(
          key: const Key('sheet-save'),
          label: context.l10n.save,
          onPressed: onSave,
        ),
      ],
    ),
  );
}
