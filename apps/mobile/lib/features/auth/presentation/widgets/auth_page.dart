import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/ui.dart';

/// A flow page of the account flow: like [FlowScaffold], but [content] run
/// edge to edge so [ListCell]s keep their own gutter, and the body under the
/// title may be any widget.
class AuthPage extends StatelessWidget {
  const AuthPage({
    super.key,
    required this.title,
    this.media,
    this.body,
    this.topBar = const AppTopBar(nav: TopBarNav.close),
    this.content = const [],
    this.bottom,
  });

  final String? title;

  /// Above the title, usually an [IconCircle].
  final Widget? media;
  final Widget? body;
  final PreferredSizeWidget? topBar;
  final List<Widget> content;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      appBar: topBar,
      body: SafeArea(
        top: topBar == null,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(
                  top: AppSpace.s8,
                  bottom: AppSpace.s24,
                ),
                children: [
                  if (media != null) ...[
                    Gutter(
                      Align(alignment: Alignment.centerLeft, child: media),
                    ),
                    const SizedBox(height: AppSpace.s24),
                  ],
                  if (title != null)
                    Gutter(
                      Semantics(
                        header: true,
                        child: Text(
                          title!,
                          style: AppText.title1.copyWith(color: c.fg),
                        ),
                      ),
                    ),
                  if (body != null) ...[
                    const SizedBox(height: AppSpace.s8),
                    Gutter(
                      DefaultTextStyle.merge(
                        style: AppText.body.copyWith(color: c.fgMuted),
                        child: body!,
                      ),
                    ),
                  ],
                  if (title != null || body != null)
                    const SizedBox(height: AppSpace.s32),
                  ...content,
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
}

/// [child] inside the 20-px screen gutter.
class Gutter extends StatelessWidget {
  const Gutter(this.child, {super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
    child: child,
  );
}

/// [text] with its one occurrence of [part] set apart: bold, or a primary
/// link when [onTap] is set.
class HighlightText extends StatefulWidget {
  const HighlightText({
    super.key,
    required this.text,
    required this.part,
    this.onTap,
    this.style,
  });

  final String text;
  final String part;
  final VoidCallback? onTap;
  final TextStyle? style;

  @override
  State<HighlightText> createState() => _HighlightTextState();
}

class _HighlightTextState extends State<HighlightText> {
  final _tap = TapGestureRecognizer();

  @override
  void dispose() {
    _tap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final i = widget.text.indexOf(widget.part);
    if (i < 0 || widget.part.isEmpty) {
      return Text(widget.text, style: widget.style);
    }
    _tap.onTap = widget.onTap;
    final link = widget.onTap != null;
    return Text.rich(
      TextSpan(
        style: widget.style,
        children: [
          TextSpan(text: widget.text.substring(0, i)),
          TextSpan(
            text: widget.part,
            recognizer: link ? _tap : null,
            style: link
                ? TextStyle(color: c.fgPrimary, fontWeight: FontWeight.w600)
                : TextStyle(color: c.fg, fontWeight: FontWeight.w600),
          ),
          TextSpan(text: widget.text.substring(i + widget.part.length)),
        ],
      ),
    );
  }
}
