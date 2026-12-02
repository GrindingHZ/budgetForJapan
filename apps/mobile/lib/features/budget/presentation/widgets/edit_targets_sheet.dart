import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../domain/entities/plan_targets.dart';

/// Edit targets (BR-BUD-07): whole numbers from 0 to 100 that add up to 100,
/// or Save is disabled with "The three parts must add up to 100%.". Returns
/// the new targets, or null when cancelled.
class EditTargetsSheet extends StatefulWidget {
  const EditTargetsSheet({super.key, required this.initial});

  final PlanTargets initial;

  static Future<PlanTargets?> show(
    BuildContext context, {
    required PlanTargets initial,
  }) => showModalBottomSheet<PlanTargets>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => EditTargetsSheet(initial: initial),
  );

  @override
  State<EditTargetsSheet> createState() => _EditTargetsSheetState();
}

class _EditTargetsSheetState extends State<EditTargetsSheet> {
  late final _needs = TextEditingController(text: '${widget.initial.needsPct}');
  late final _wants = TextEditingController(text: '${widget.initial.wantsPct}');
  late final _savings = TextEditingController(
    text: '${widget.initial.savingsPct}',
  );

  @override
  void dispose() {
    _needs.dispose();
    _wants.dispose();
    _savings.dispose();
    super.dispose();
  }

  static int? _read(TextEditingController c) {
    final v = int.tryParse(c.text.trim());
    return v == null || v < 0 || v > 100 ? null : v;
  }

  PlanTargets? get _targets {
    final n = _read(_needs);
    final w = _read(_wants);
    final s = _read(_savings);
    if (n == null || w == null || s == null) return null;
    return PlanTargets(needsPct: n, wantsPct: w, savingsPct: s);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final t = _targets;
    final valid = t != null && t.isValid;
    final total = [
      _needs,
      _wants,
      _savings,
    ].fold<int>(0, (sum, ctl) => sum + (_read(ctl) ?? 0));

    Widget field(
      Key key,
      String label,
      TextEditingController ctl,
      Color color,
    ) => Padding(
      padding: const EdgeInsets.only(bottom: BoLuiSpace.s),
      child: TextField(
        key: key,
        controller: ctl,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(3),
        ],
        decoration: InputDecoration(
          labelText: label,
          suffixText: '%',
          prefixIcon: Icon(Icons.circle, size: 12, color: color),
        ),
        onChanged: (_) => setState(() {}),
      ),
    );

    return Padding(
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
          Text(l.editTargets, style: BoLuiType.title),
          const SizedBox(height: BoLuiSpace.xs),
          Text(
            l.targetsBody,
            style: BoLuiType.caption.copyWith(color: c.muted),
          ),
          const SizedBox(height: BoLuiSpace.m),
          field(const Key('target-needs'), l.bucketNeeds, _needs, c.needs),
          field(const Key('target-wants'), l.bucketWants, _wants, c.wants),
          field(
            const Key('target-savings'),
            l.bucketSavings,
            _savings,
            c.savings,
          ),
          Text(
            l.targetsTotal(total),
            key: const Key('targets-total'),
            style: BoLuiType.label,
          ),
          if (!valid) ...[
            const SizedBox(height: BoLuiSpace.xs),
            Text(
              l.targetsMustAddUp,
              key: const Key('targets-error'),
              style: BoLuiType.label.copyWith(color: c.danger),
            ),
          ],
          const SizedBox(height: BoLuiSpace.m),
          FilledButton(
            key: const Key('targets-save'),
            onPressed: valid ? () => Navigator.pop(context, t) : null,
            child: Text(l.save),
          ),
        ],
      ),
    );
  }
}
