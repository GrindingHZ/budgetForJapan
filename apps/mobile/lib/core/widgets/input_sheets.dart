import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import '../theme/tokens.dart';
import '../utils/money.dart';
import '../utils/periods.dart';

/// Small edit sheets shared by Check payments, Payment and Add payment (BR-CHK-03).
abstract final class InputSheets {
  /// A text field sheet. Returns the text, or null when cancelled.
  static Future<String?> text(
    BuildContext context, {
    required String title,
    String initial = '',
    String? hint,
    int maxLength = 120,
  }) => showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _TextSheet(
      title: title,
      initial: initial,
      hint: hint,
      maxLength: maxLength,
    ),
  );

  /// An amount sheet. Returns a positive amount, or null when cancelled.
  static Future<Decimal?> amount(
    BuildContext context, {
    required Decimal initial,
  }) => showModalBottomSheet<Decimal>(
    context: context,
    isScrollControlled: true,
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
    required this.title,
    required this.initial,
    required this.hint,
    required this.maxLength,
  });

  final String title;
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
    title: widget.title,
    onSave: () => Navigator.of(context).pop(_controller.text.trim()),
    child: TextField(
      key: const Key('sheet-text'),
      controller: _controller,
      autofocus: true,
      maxLength: widget.maxLength,
      decoration: InputDecoration(hintText: widget.hint),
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
    title: context.l10n.fieldAmount,
    onSave: _save,
    child: TextField(
      key: const Key('sheet-amount'),
      controller: _controller,
      autofocus: true,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      decoration: InputDecoration(prefixText: 'RM ', errorText: _error),
      style: BoLuiType.title.copyWith(fontFeatures: BoLuiType.tabular),
      onSubmitted: (_) => _save(),
    ),
  );
}

class _SheetFrame extends StatelessWidget {
  const _SheetFrame({
    required this.title,
    required this.child,
    required this.onSave,
  });

  final String title;
  final Widget child;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      BoLuiSpace.m,
      0,
      BoLuiSpace.m,
      MediaQuery.viewInsetsOf(context).bottom + BoLuiSpace.m,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: BoLuiType.title),
        const SizedBox(height: BoLuiSpace.m),
        child,
        const SizedBox(height: BoLuiSpace.s),
        FilledButton(
          key: const Key('sheet-save'),
          onPressed: onSave,
          child: Text(context.l10n.save),
        ),
      ],
    ),
  );
}
