import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/l10n.dart';
import '../../domain/entities/insight.dart';
import '../providers/insights_providers.dart';

/// Dev builds only (E2E-10): "Generate now" runs the insight job for a month
/// on an `AUTH_MODE=dev` server. Shows nothing when
/// [devInsightGeneratorProvider] is null (staging, prod).
class GenerateNowAction extends ConsumerStatefulWidget {
  const GenerateNowAction({
    super.key,
    required this.month,
    required this.onDone,
  });

  /// The month (`YYYY-MM`) to build, read at the tap.
  final String Function() month;
  final void Function(String month) onDone;

  @override
  ConsumerState<GenerateNowAction> createState() => _GenerateNowActionState();
}

class _GenerateNowActionState extends ConsumerState<GenerateNowAction> {
  var _busy = false;

  Future<void> _run(
    Future<GenerateResult> Function(String month) generate,
  ) async {
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final month = widget.month();
    setState(() => _busy = true);
    try {
      final r = await generate(month);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            l.insightsGenerated(r.month, r.written, r.ai, r.template),
          ),
        ),
      );
      widget.onDone(month);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l.errorGeneric)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final generate = ref.watch(devInsightGeneratorProvider);
    if (generate == null) return const SizedBox.shrink();
    return TextButton.icon(
      key: const Key('insights-generate'),
      onPressed: _busy ? null : () => _run(generate),
      icon: _busy
          ? const SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.bolt_outlined),
      label: Text(context.l10n.insightsGenerateNow),
    );
  }
}
