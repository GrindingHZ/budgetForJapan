import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

enum _Tone { neutral, tint, primary }

/// An icon centred in a filled circle: grey by default, tinted for
/// categories, or the primary wash for promos and empty states.
class IconCircle extends StatelessWidget {
  const IconCircle(this.icon, {super.key, this.size = AppSize.media})
    : _tone = _Tone.neutral,
      tint = null;

  /// Category style: [tint] at low opacity behind an icon in [tint].
  const IconCircle.category(
    this.icon, {
    super.key,
    required Color this.tint,
    this.size = AppSize.media,
  }) : _tone = _Tone.tint;

  /// Primary wash behind a primary icon.
  const IconCircle.primary(this.icon, {super.key, this.size = AppSize.media})
    : _tone = _Tone.primary,
      tint = null;

  final IconData icon;
  final double size;
  final Color? tint;
  final _Tone _tone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (bg, fg) = switch (_tone) {
      _Tone.neutral => (c.bgAlternate, c.fg),
      _Tone.tint => (tint!.withValues(alpha: 0.14), tint!),
      _Tone.primary => (c.bgPrimaryWash, c.fgPrimary),
    };
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Icon(icon, size: size * 0.5, color: fg),
    );
  }
}
