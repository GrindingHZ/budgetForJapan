import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../l10n/l10n.dart';
import 'ui/ui.dart';

/// A screen another agent fills later (Plan, Social, Insights, Settings items).
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({
    super.key,
    required this.title,
    this.showAppBar = true,
  });

  final String title;
  final bool showAppBar;

  @override
  Widget build(BuildContext context) {
    final body = PlaceholderBody(title: title);
    return showAppBar
        ? Scaffold(
            appBar: AppTopBar(title: title),
            body: body,
          )
        : Scaffold(body: SafeArea(child: body));
  }
}

class PlaceholderBody extends StatelessWidget {
  const PlaceholderBody({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      child: EmptyState(
        icon: PhosphorIconsRegular.hammer,
        title: title,
        body: context.l10n.placeholderBody,
      ),
    ),
  );
}
