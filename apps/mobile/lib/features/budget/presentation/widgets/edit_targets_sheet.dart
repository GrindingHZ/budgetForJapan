import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/widgets/bucket_widgets.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../categories/domain/entities/category.dart';
import '../../domain/entities/plan_targets.dart';

/// Edit targets (BR-BUD-07): whole numbers from 0 to 100 that add up to 100,
/// or Save is disabled with "The three parts must add up to 100%.". Each part
/// has a slider and a number field. Returns the new targets, or null when
/// cancelled.
class EditTargetsSheet extends StatefulWidget {
  const EditTargetsSheet({super.key, required this.initial});

  final PlanTargets initial;

  static Future<PlanTargets?> show(
    BuildContext context, {
    required PlanTargets initial,
  }) => showAppBottomSheet<PlanTargets>(
    // Over the bottom navigation, not inside the Plan tab.
    context: Navigator.of(context, rootNavigator: true).context,
    title: context.l10n.editTargets,
    builder: (_) => EditTargetsSheet(initial: initial),
  );

  @override
  State<EditTargetsSheet> createState() => _EditTargetsSheetState();
}

class _EditTargetsSheetState extends State<EditTargetsSheet> {
  late final _fields = {
    Bucket.needs: TextEditingController(text: '${widget.initial.needsPct}'),
    Bucket.wants: TextEditingController(text: '${widget.initial.wantsPct}'),
    Bucket.savings: TextEditingController(text: '${widget.initial.savingsPct}'),
  };

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  int? _read(Bucket b) {
    final v = int.tryParse(_fields[b]!.text.trim());
    return v == null || v < 0 || v > 100 ? null : v;
  }

  PlanTargets? get _targets {
    final n = _read(Bucket.needs);
    final w = _read(Bucket.wants);
    final s = _read(Bucket.savings);
    if (n == null || w == null || s == null) return null;
    return PlanTargets(needsPct: n, wantsPct: w, savingsPct: s);
  }

  void _slide(Bucket b, double v) {
    final text = '${v.round()}';
    _fields[b]!.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final t = _targets;
    final valid = t != null && t.isValid;
    final total = Bucket.values.fold<int>(0, (sum, b) => sum + (_read(b) ?? 0));

    Widget part(Bucket b) {
      final color = b.color(c);
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpace.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconCircle.category(b.icon, tint: color),
                const SizedBox(width: AppSpace.s12),
                Expanded(
                  child: Text(
                    b.label(l),
                    style: AppText.headline.copyWith(color: c.fg),
                  ),
                ),
                SizedBox(
                  width: 96,
                  child: AppTextField(
                    key: Key('target-${b.name}'),
                    controller: _fields[b],
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(3),
                    ],
                    suffix: const Text('%'),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: color,
                thumbColor: color,
                inactiveTrackColor: c.bgAlternate,
                overlayColor: color.withValues(alpha: 0.12),
                trackHeight: AppSpace.s6,
                thumbShape: const RoundSliderThumbShape(
                  enabledThumbRadius: 12,
                  elevation: 0,
                  pressedElevation: 0,
                ),
                padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
                showValueIndicator: ShowValueIndicator.never,
              ),
              child: Slider(
                key: Key('target-slider-${b.name}'),
                value: (_read(b) ?? 0).toDouble(),
                max: 100,
                divisions: 100,
                label: '${_read(b) ?? 0}%',
                semanticFormatterCallback: (v) => '${b.label(l)} ${v.round()}%',
                onChanged: (v) => _slide(b, v),
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.targetsBody, style: AppText.body.copyWith(color: c.fgMuted)),
          const SizedBox(height: AppSpace.s24),
          for (final b in Bucket.values) part(b),
          Row(
            children: [
              Expanded(
                child: Text(
                  l.targetsTotal(total),
                  key: const Key('targets-total'),
                  style: AppText.money(
                    AppText.headline,
                  ).copyWith(color: valid ? c.fg : c.fgNegative),
                ),
              ),
            ],
          ),
          if (!valid) ...[
            const SizedBox(height: AppSpace.s4),
            Text(
              l.targetsMustAddUp,
              key: const Key('targets-error'),
              style: AppText.label2.copyWith(color: c.fgNegative),
            ),
          ],
          const SizedBox(height: AppSpace.s24),
          PrimaryButton(
            key: const Key('targets-save'),
            label: l.save,
            onPressed: valid ? () => Navigator.pop(context, t) : null,
          ),
        ],
      ),
    );
  }
}
