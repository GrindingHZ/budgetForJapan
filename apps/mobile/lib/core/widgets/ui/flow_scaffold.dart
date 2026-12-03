import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import 'app_top_bar.dart';

/// Big title and muted body at the top of a flow screen.
class FlowHeader extends StatelessWidget {
  const FlowHeader({super.key, required this.title, this.body});

  final String title;
  final String? body;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: AppText.title1.copyWith(color: c.fg)),
        ),
        if (body != null) ...[
          const SizedBox(height: AppSpace.s8),
          Text(body!, style: AppText.body.copyWith(color: c.fgMuted)),
        ],
      ],
    );
  }
}

/// A flow screen: top bar (close X by default), [FlowHeader], scrolling
/// [children], and a [bottom] area pinned above the keyboard.
class FlowScaffold extends StatelessWidget {
  const FlowScaffold({
    super.key,
    required this.title,
    this.body,
    this.topBar = const AppTopBar(nav: TopBarNav.close),
    this.children = const [],
    this.bottom,
  });

  final String title;
  final String? body;
  final PreferredSizeWidget? topBar;
  final List<Widget> children;

  /// Usually a [PrimaryButton], optionally with legal text under it.
  final Widget? bottom;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: topBar,
    body: SafeArea(
      top: topBar == null,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter,
                AppSpace.s8,
                AppSpace.gutter,
                AppSpace.s24,
              ),
              children: [
                FlowHeader(title: title, body: body),
                const SizedBox(height: AppSpace.s32),
                ...children,
              ],
            ),
          ),
          if (bottom != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter,
                AppSpace.s8,
                AppSpace.gutter,
                AppSpace.s16,
              ),
              child: bottom,
            ),
        ],
      ),
    ),
  );
}
