import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Pages slide in from the right over the previous page, which drifts left
/// and dims (parallax), and slide back with a drag that starts anywhere on
/// the page. Full-screen dialogs rise from the bottom instead.
class SlidePageTransitionsBuilder extends PageTransitionsBuilder {
  const SlidePageTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 420);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 380);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (route.fullscreenDialog) {
      return _RiseTransition(animation: animation, child: child);
    }
    return _SlideTransition(
      primary: animation,
      secondary: secondaryAnimation,
      // Follow the finger exactly while it drags; ease only when released.
      linear: route.navigator?.userGestureInProgress ?? false,
      child: _SwipeBack(route: route, child: child),
    );
  }
}

const _curve = Curves.fastEaseInToSlowEaseOut;

class _SlideTransition extends StatelessWidget {
  const _SlideTransition({
    required this.primary,
    required this.secondary,
    required this.linear,
    required this.child,
  });

  final Animation<double> primary;
  final Animation<double> secondary;
  final bool linear;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final inAnim = linear
        ? primary
        : CurvedAnimation(
            parent: primary,
            curve: _curve,
            reverseCurve: _curve.flipped,
          );
    final outAnim = linear
        ? secondary
        : CurvedAnimation(
            parent: secondary,
            curve: _curve,
            reverseCurve: _curve.flipped,
          );
    final dim = dark ? 0.32 : 0.08;
    return SlideTransition(
      position: Tween(
        begin: Offset.zero,
        end: const Offset(-0.3, 0),
      ).animate(outAnim),
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          SlideTransition(
            position: Tween(
              begin: const Offset(1, 0),
              end: Offset.zero,
            ).animate(inAnim),
            textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
            child: _EdgeShadow(animation: primary, child: child),
          ),
          // The page underneath darkens a little as the next one covers it.
          IgnorePointer(
            child: FadeTransition(
              opacity: outAnim,
              child: ColoredBox(color: Colors.black.withValues(alpha: dim)),
            ),
          ),
        ],
      ),
    );
  }
}

/// A soft edge only while the page moves, so it reads as a sheet of paper
/// over the page below; at rest the UI stays flat.
class _EdgeShadow extends StatelessWidget {
  const _EdgeShadow({required this.animation, required this.child});

  static const _shadow = BoxDecoration(
    boxShadow: [
      BoxShadow(
        color: Color(0x1F000000),
        blurRadius: 18,
        offset: Offset(-4, 0),
      ),
    ],
  );

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: animation,
    child: child,
    builder: (context, child) {
      final moving = animation.value > 0 && animation.value < 1;
      // Always the same wrapper: changing the tree mid-drag would rebuild
      // the page and drop the gesture.
      return DecoratedBox(
        decoration: moving ? _shadow : const BoxDecoration(),
        child: child,
      );
    },
  );
}

class _RiseTransition extends StatelessWidget {
  const _RiseTransition({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) => SlideTransition(
    position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(
      CurvedAnimation(
        parent: animation,
        curve: _curve,
        reverseCurve: _curve.flipped,
      ),
    ),
    child: child,
  );
}

/// Drag right anywhere on the page to go back. Widgets inside that drag
/// horizontally themselves (card stacks, charts, chip rows) get the gesture
/// first, because they join the gesture arena before this detector.
class _SwipeBack extends StatefulWidget {
  const _SwipeBack({required this.route, required this.child});

  final PageRoute<dynamic> route;
  final Widget child;

  @override
  State<_SwipeBack> createState() => _SwipeBackState();
}

class _SwipeBackState extends State<_SwipeBack> {
  /// Screen widths per second that count as a fling.
  static const _fling = 1.0;

  double _value = 1;
  bool _dragging = false;

  PageRoute<dynamic> get _route => widget.route;

  bool get _enabled =>
      _route.popGestureEnabled &&
      !(_route.navigator?.userGestureInProgress ?? true);

  double get _width => context.size?.width ?? 1;

  double _sign() =>
      Directionality.of(context) == TextDirection.rtl ? -1.0 : 1.0;

  void _start(DragStartDetails _) {
    if (!_enabled) return;
    _dragging = true;
    _value = 1;
    _route.handleStartBackGesture(progress: _value);
  }

  void _update(DragUpdateDetails d) {
    if (!_dragging) return;
    _value = (_value - _sign() * d.primaryDelta! / _width).clamp(0.0, 1.0);
    _route.handleUpdateBackGestureProgress(progress: _value);
  }

  void _end(DragEndDetails d) {
    if (!_dragging) return;
    _dragging = false;
    final velocity = _sign() * d.velocity.pixelsPerSecond.dx / _width;
    final back = velocity.abs() >= _fling ? velocity > 0 : _value < 0.5;
    back ? _commit() : _route.handleCancelBackGesture();
  }

  void _cancel() {
    if (!_dragging) return;
    _dragging = false;
    _route.handleCancelBackGesture();
  }

  /// Pops from where the finger left the page; the route's own commit would
  /// restart the exit from fully open.
  void _commit() {
    final navigator = _route.navigator;
    final animation = _route.animation;
    if (navigator == null || animation == null) return;
    navigator.pop();
    if (!animation.isAnimating) {
      navigator.didStopUserGesture();
      return;
    }
    late final AnimationStatusListener done;
    done = (status) {
      if (status.isAnimating) return;
      animation.removeStatusListener(done);
      navigator.didStopUserGesture();
    };
    animation.addStatusListener(done);
  }

  @override
  void dispose() {
    if (_dragging) _route.navigator?.didStopUserGesture();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RawGestureDetector(
    behavior: HitTestBehavior.translucent,
    gestures: {
      _BackDragRecognizer:
          GestureRecognizerFactoryWithHandlers<_BackDragRecognizer>(
            () =>
                _BackDragRecognizer(enabled: () => _enabled, debugOwner: this),
            (r) => r
              ..onStart = _start
              ..onUpdate = _update
              ..onEnd = _end
              ..onCancel = _cancel
              ..dragStartBehavior = DragStartBehavior.down,
          ),
    },
    child: widget.child,
  );
}

class _BackDragRecognizer extends HorizontalDragGestureRecognizer {
  _BackDragRecognizer({required this.enabled, super.debugOwner});

  final bool Function() enabled;

  @override
  bool isPointerAllowed(PointerEvent event) =>
      enabled() && super.isPointerAllowed(event);
}
