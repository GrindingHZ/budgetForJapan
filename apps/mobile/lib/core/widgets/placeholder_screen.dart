import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme/tokens.dart';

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
            appBar: AppBar(title: Text(title)),
            body: body,
          )
        : Scaffold(body: SafeArea(child: body));
  }
}

class PlaceholderBody extends StatelessWidget {
  const PlaceholderBody({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final c = BoLuiColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(BoLuiSpace.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.construction_outlined, size: 40, color: c.muted),
            const SizedBox(height: BoLuiSpace.m),
            Text(title, style: BoLuiType.title),
            const SizedBox(height: BoLuiSpace.s),
            Text(
              context.l10n.placeholderBody,
              textAlign: TextAlign.center,
              style: BoLuiType.body.copyWith(color: c.muted),
            ),
          ],
        ),
      ),
    );
  }
}
