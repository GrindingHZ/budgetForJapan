import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// Bold section title with an optional primary link on the right.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpace.gutter,
      AppSpace.s24,
      AppSpace.gutter,
      AppSpace.s8,
    ),
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: AppText.title3.copyWith(color: c.fg)),
            ),
          ),
          if (actionLabel != null)
            InkWell(
              onTap: onAction,
              borderRadius: BorderRadius.circular(AppRadius.r8),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.s4,
                  vertical: AppSpace.s4,
                ),
                child: Text(
                  actionLabel!,
                  style: AppText.label1.copyWith(color: c.fgPrimary),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
