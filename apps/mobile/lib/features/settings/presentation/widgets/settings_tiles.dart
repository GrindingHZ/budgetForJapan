import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/ui/ui.dart';

/// A section header in Settings and Developer options.
class SettingsHeader extends StatelessWidget {
  const SettingsHeader(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => SectionHeader(title: title);
}

/// A row that opens [route]: icon circle, title, chevron.
class SettingsLink extends StatelessWidget {
  const SettingsLink({
    super.key,
    required this.icon,
    required this.title,
    required this.route,
    this.description,
  });

  final IconData icon;
  final String title;
  final String route;
  final String? description;

  @override
  Widget build(BuildContext context) => ListCell.navigation(
    media: IconCircle(icon),
    title: title,
    description: description,
    onTap: () => context.push(route),
  );
}
