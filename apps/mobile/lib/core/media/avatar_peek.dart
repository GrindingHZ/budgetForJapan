import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/tokens.dart';

/// Hold [child] (an avatar) to see the photo at [url] big, in a circle over
/// the blurred screen, like Instagram; letting go puts it away.
class AvatarPeek extends StatefulWidget {
  const AvatarPeek({super.key, required this.url, required this.child});

  final String url;
  final Widget child;

  @override
  State<AvatarPeek> createState() => _AvatarPeekState();
}

class _AvatarPeekState extends State<AvatarPeek>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  late final CurvedAnimation _curve;
  OverlayEntry? _entry;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: AppMotion.moderate2,
      reverseDuration: AppMotion.moderate1,
    );
    _curve = CurvedAnimation(parent: _anim, curve: AppMotion.global);
  }

  @override
  void dispose() {
    _remove();
    _curve.dispose();
    _anim.dispose();
    super.dispose();
  }

  bool get _reduce => MediaQuery.disableAnimationsOf(context);

  void _show() {
    HapticFeedback.mediumImpact();
    if (_entry == null) {
      _entry = OverlayEntry(
        builder: (_) => AvatarPeekOverlay(url: widget.url, animation: _curve),
      );
      Overlay.of(context, rootOverlay: true).insert(_entry!);
    }
    _reduce ? _anim.value = 1 : _anim.forward();
  }

  Future<void> _hide() async {
    if (_entry == null) return;
    _reduce ? _anim.value = 0 : await _anim.reverse();
    if (mounted && _anim.isDismissed) _remove();
  }

  void _remove() {
    _entry?.remove();
    _entry?.dispose();
    _entry = null;
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onLongPressStart: (_) => _show(),
    onLongPressEnd: (_) => _hide(),
    onLongPressCancel: _hide,
    child: widget.child,
  );
}

/// The enlarged circle over the blurred, dimmed screen; [animation] runs
/// 0 (hidden) to 1.
class AvatarPeekOverlay extends StatelessWidget {
  const AvatarPeekOverlay({
    super.key,
    required this.url,
    required this.animation,
  });

  final String url;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final side = math.min(size.width * 0.72, 320.0);
    final t = animation;
    return IgnorePointer(
      child: AnimatedBuilder(
        key: const Key('avatar-peek'),
        animation: t,
        builder: (context, child) => Stack(
          fit: StackFit.expand,
          children: [
            BackdropFilter(
              filter: ui.ImageFilter.blur(
                sigmaX: 18 * t.value,
                sigmaY: 18 * t.value,
              ),
              child: ColoredBox(
                color: Colors.black.withValues(alpha: 0.45 * t.value),
              ),
            ),
            Center(
              child: Opacity(
                opacity: t.value,
                child: Transform.scale(
                  scale: 0.8 + 0.2 * t.value,
                  child: child,
                ),
              ),
            ),
          ],
        ),
        child: ClipOval(
          child: SizedBox.square(
            dimension: side,
            child: Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  const ColoredBox(color: Colors.black26),
            ),
          ),
        ),
      ),
    );
  }
}
