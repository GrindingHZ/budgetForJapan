import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../l10n/l10n.dart';
import '../theme/tokens.dart';
import '../utils/periods.dart';
import 'ui/ui.dart';

/// The month in a header as a button with a caret: tap to pick a month.
class MonthPickerButton extends StatelessWidget {
  const MonthPickerButton({
    super.key,
    required this.label,
    required this.onTap,
    this.style,
  });

  final String label;
  final VoidCallback onTap;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: label,
      hint: context.l10n.monthPickerHint,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s8,
            vertical: AppSpace.s6,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style ?? AppText.headline.copyWith(color: c.fg),
                ),
              ),
              const SizedBox(width: AppSpace.s4),
              Icon(
                PhosphorIconsBold.caretDown,
                size: AppSize.iconS,
                color: c.fgMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A sheet of the [months] that have data, by year, newest first; returns
/// the one tapped.
Future<YearMonth?> pickMonth(
  BuildContext context, {
  required List<YearMonth> months,
  required YearMonth selected,
}) => showAppBottomSheet<YearMonth>(
  context: context,
  title: context.l10n.monthPickerTitle,
  builder: (context) => _MonthGrid(months: months, selected: selected),
);

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({required this.months, required this.selected});

  final List<YearMonth> months;
  final YearMonth selected;

  static final _short = DateFormat('MMM', 'en_US');

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final years = <int, List<YearMonth>>{};
    for (final m in months) {
      years.putIfAbsent(m.year, () => []).add(m);
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final MapEntry(key: year, value: list) in years.entries) ...[
            Padding(
              padding: const EdgeInsets.only(
                top: AppSpace.s8,
                bottom: AppSpace.s12,
              ),
              child: Text(
                '$year',
                style: AppText.headline.copyWith(color: c.fgMuted),
              ),
            ),
            LayoutBuilder(
              builder: (context, box) {
                const gap = AppSpace.s8;
                final w = (box.maxWidth - 3 * gap) / 4;
                // Jan to Dec, left to right, as on a calendar.
                final ordered = [...list]..sort((a, b) => a.compareTo(b));
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final m in ordered)
                      SizedBox(
                        width: w,
                        child: _MonthChip(
                          key: Key('month-${m.year}-${m.month}'),
                          label: _short.format(DateTime.utc(m.year, m.month)),
                          selected: m == selected,
                          onTap: () => Navigator.of(context).pop(m),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: AppSpace.s12),
          ],
        ],
      ),
    );
  }
}

class _MonthChip extends StatelessWidget {
  const _MonthChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? c.bgInverse : c.bgAlternate,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 44,
            child: Center(
              child: Text(
                label,
                style: AppText.label1.copyWith(
                  color: selected ? c.fgInverse : c.fg,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
