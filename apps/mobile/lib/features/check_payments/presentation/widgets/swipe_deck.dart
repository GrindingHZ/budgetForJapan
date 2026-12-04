import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/theme/tokens.dart';
import '../providers/check_payments_controller.dart';

/// The tuning of the swipe. Distances are fractions of the card width.
abstract final class SwipeMotion {
  /// How far a card must travel to commit when let go.
  static const threshold = 0.35;

  /// A flick at least this fast (logical px/s) commits from any distance.
  static const flingVelocity = 700.0;

  /// Rotation at one card width of travel, about a point below the centre.
  static const maxAngle = 10 * math.pi / 180;
  static const pivot = Alignment(0, 0.9);

  /// Where a card that flew off ends: past the screen edge with its rotation.
  static const offScreen = 1.3;

  /// How far the next card has risen when the top one reaches the threshold.
  static const pull = 0.7;

  /// How far each waiting card peeks out below the one above it, and how much
  /// smaller it is.
  static const peek = AppSpace.s8;
  static const behindScale = 0.05;

  /// Most opaque the action colour gets over the card.
  static const overlayAlpha = 0.94;

  static const flyOff = AppMotion.moderate3;
  static const flyOffCurve = Cubic(0.2, 0.6, 0.35, 1);
  static const rise = AppMotion.moderate3;
  static const flyIn = AppMotion.slow1;

  /// Spring back under the threshold: a little overshoot, settles in ~300 ms.
  static const spring = SpringDescription(mass: 1, stiffness: 500, damping: 30);
}

/// A card that Undo brings back: it flies in from the side it left.
class SwipeFlyIn {
  const SwipeFlyIn(this.id, {required this.save});

  final String id;

  /// A saved card left to the right; a Not a payment card to the left.
  final bool save;
}

/// The Check payments stack: the top card follows the finger, tilts, and shows
/// the action it will take (green Save to the right, grey Not a payment to the
/// left). Past [SwipeMotion.threshold] or with a flick it flies off and the
/// next card rises; under it, it springs back. The buttons call [fly].
class SwipeDeck extends StatefulWidget {
  const SwipeDeck({
    super.key,
    required this.cards,
    required this.cardBuilder,
    required this.onSwipe,
    required this.onBlocked,
    required this.saveLabel,
    required this.notAPaymentLabel,
    this.flyIn,
    this.onBusyChanged,
  });

  /// Waiting cards, the top one first.
  final List<CheckCardView> cards;
  final Widget Function(CheckCardView card) cardBuilder;

  /// Holds the swipe. Returns false when nothing was held: the card stays.
  final bool Function(CheckCardView card, bool save) onSwipe;

  /// A right swipe on a card that cannot be saved yet (BR-CHK-04).
  final VoidCallback onBlocked;
  final String saveLabel;
  final String notAPaymentLabel;

  /// The card Undo brought back. Each new object plays once.
  final SwipeFlyIn? flyIn;

  /// True while a card flies off, so the screen keeps the stack until it has.
  final ValueChanged<bool>? onBusyChanged;

  @override
  State<SwipeDeck> createState() => SwipeDeckState();
}

class _Leaving {
  _Leaving(this.card, this.save, this.x);

  final CheckCardView card;
  final bool save;
  final AnimationController x;
}

class SwipeDeckState extends State<SwipeDeck> with TickerProviderStateMixin {
  /// The top card's offset, in card widths.
  late final AnimationController _x = AnimationController.unbounded(
    vsync: this,
  );

  /// How far the stack lags behind its rest place, in cards: 1 → 0 when the
  /// next card rises, -1 → 0 when Undo pushes the stack back.
  late final AnimationController _lag = AnimationController.unbounded(
    vsync: this,
  );

  /// The bump of the icon when the drag passes the threshold.
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: AppMotion.moderate1,
  );

  final List<_Leaving> _leaving = [];
  SwipeFlyIn? _flewIn;
  String? _topId;
  double _width = 1;

  /// The finger's offset before the resistance of a blocked Save.
  double _raw = 0;
  bool _past = false;
  bool _dragging = false;

  /// The action the top card last showed. A spring past the centre does not
  /// flash the other one.
  bool _side = true;

  bool get _reduceMotion => MediaQuery.disableAnimationsOf(context);

  List<CheckCardView> get _visible => [
    for (final c in widget.cards)
      if (!_leaving.any((l) => l.card.payment.id == c.payment.id)) c,
  ];

  CheckCardView? get _top => _visible.firstOrNull;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _topId ??= _top?.payment.id;
    _maybeFlyIn();
  }

  @override
  void didUpdateWidget(SwipeDeck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_maybeFlyIn()) return;
    final top = _top?.payment.id;
    if (top != _topId) {
      // Another card came to the top without a swipe here: start it at rest.
      _topId = top;
      if (!_dragging) _resetTop();
    }
  }

  @override
  void dispose() {
    final leaving = [..._leaving];
    _leaving.clear();
    for (final l in leaving) {
      l.x.dispose();
    }
    _x.dispose();
    _lag.dispose();
    _pop.dispose();
    super.dispose();
  }

  void _resetTop() {
    _x.stop();
    _x.value = 0;
    _raw = 0;
    _past = false;
  }

  /// Plays Undo's fly-in when [SwipeDeck.flyIn] names the new top card.
  bool _maybeFlyIn() {
    final f = widget.flyIn;
    if (f == null || identical(f, _flewIn)) return false;
    if (widget.cards.firstOrNull?.payment.id != f.id) return false;
    _flewIn = f;
    var from = f.save ? SwipeMotion.offScreen : -SwipeMotion.offScreen;
    final leaving = _leaving.where((l) => l.card.payment.id == f.id);
    if (leaving.isNotEmpty) {
      // Still on its way out: it turns around where it is.
      final l = leaving.first;
      from = l.x.value;
      _leaving.remove(l);
      l.x
        ..stop()
        ..dispose();
      if (_leaving.isEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _leaving.isEmpty) widget.onBusyChanged?.call(false);
        });
      }
    }
    _topId = f.id;
    _side = f.save;
    _dragging = false;
    _raw = 0;
    _past = false;
    if (_reduceMotion) {
      _x.value = 0;
      _lag.value = 0;
      return true;
    }
    _x.value = from;
    _x.animateTo(
      0,
      duration: SwipeMotion.flyIn,
      curve: AppMotion.enterExpressive,
    );
    // The card that was on top sinks back to second place.
    _lag.value = _lag.value - 1;
    _lag.animateTo(
      0,
      duration: SwipeMotion.flyIn,
      curve: AppMotion.enterExpressive,
    );
    return true;
  }

  /// Flies the top card off as if swiped (the Save / Not a payment buttons).
  /// Returns whether the swipe was held.
  bool fly({required bool save}) {
    final top = _top;
    if (top == null || (save && !top.canSave)) return false;
    return _commit(top, save);
  }

  double _progress(double x) =>
      (x.abs() / SwipeMotion.threshold).clamp(0.0, 1.0);

  /// A blocked Save gives way less and less, and never reaches the threshold.
  static const _blockedLimit = SwipeMotion.threshold * 0.6;

  bool get _blocked => !(_top?.canSave ?? true);

  double _resist(double raw) => raw <= 0 || !_blocked
      ? raw
      : _blockedLimit * (1 - math.exp(-raw / _blockedLimit));

  double _unresist(double x) => x <= 0 || !_blocked
      ? x
      : -_blockedLimit *
            math.log(1 - (x / _blockedLimit).clamp(0, 0.999).toDouble());

  void _onStart(DragStartDetails d) {
    if (_top == null) return;
    _dragging = true;
    _x.stop();
    _raw = _unresist(_x.value);
  }

  void _onUpdate(DragUpdateDetails d) {
    if (!_dragging) return;
    _raw += (d.primaryDelta ?? 0) / _width;
    _x.value = _resist(_raw);
    if (_x.value != 0) _side = _x.value > 0;
    final past = _x.value.abs() >= SwipeMotion.threshold;
    if (past != _past) {
      _past = past;
      if (past) {
        unawaited(HapticFeedback.selectionClick());
        if (!_reduceMotion) _pop.forward(from: 0);
      }
    }
  }

  void _onEnd(DragEndDetails d) {
    if (!_dragging) return;
    _dragging = false;
    final top = _top;
    if (top == null) return;
    final v = d.primaryVelocity ?? 0;
    final x = _raw;
    final flung = v.abs() >= SwipeMotion.flingVelocity;
    bool? save;
    if (x.abs() >= SwipeMotion.threshold) {
      // A flick back the other way cancels.
      if (!(flung && v.sign != x.sign)) save = x > 0;
    } else if (flung && (x == 0 || v.sign == x.sign)) {
      save = v > 0;
    }
    if (save == true && !top.canSave) {
      widget.onBlocked();
      save = null;
    }
    if (save == null || !_commit(top, save)) _springBack(v / _width);
  }

  void _onCancel() {
    if (!_dragging) return;
    _dragging = false;
    _springBack(0);
  }

  void _springBack(double velocity) {
    _raw = 0;
    _past = false;
    if (_reduceMotion) {
      _x.value = 0;
      return;
    }
    _x.animateWith(SpringSimulation(SwipeMotion.spring, _x.value, 0, velocity));
  }

  bool _commit(CheckCardView card, bool save) {
    final from = _x.value;
    final pulled = SwipeMotion.pull * _progress(from);
    _x.stop();
    if (!widget.onSwipe(card, save)) return false;
    _x.value = 0;
    _raw = 0;
    _past = false;
    _dragging = false;
    if (_reduceMotion) {
      _lag.value = 0;
      return true;
    }
    final x = AnimationController.unbounded(vsync: this, value: from);
    final leaving = _Leaving(card, save, x);
    setState(() => _leaving.add(leaving));
    _topId = _top?.payment.id;
    if (_leaving.length == 1) widget.onBusyChanged?.call(true);
    x
        .animateTo(
          save ? SwipeMotion.offScreen : -SwipeMotion.offScreen,
          duration: SwipeMotion.flyOff,
          curve: SwipeMotion.flyOffCurve,
        )
        .whenCompleteOrCancel(() {
          if (!mounted || !_leaving.remove(leaving)) return;
          x.dispose();
          setState(() {});
          if (_leaving.isEmpty) widget.onBusyChanged?.call(false);
        });
    // The next card starts where the drag pulled it (and where an earlier
    // rise had got to) and rises into place.
    _lag.value = _lag.value + 1 - pulled;
    _lag.animateTo(
      0,
      duration: SwipeMotion.rise,
      curve: AppMotion.enterExpressive,
    );
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final cards = _visible;
    final top = cards.firstOrNull;
    // Built once per change, not per frame: the frames only move them.
    final topChild = top == null
        ? null
        : Semantics(
            container: true,
            customSemanticsActions: {
              if (top.canSave)
                CustomSemanticsAction(label: widget.saveLabel): () =>
                    fly(save: true),
              CustomSemanticsAction(label: widget.notAPaymentLabel): () =>
                  fly(save: false),
            },
            child: GestureDetector(
              key: ValueKey('dismiss-${top.payment.id}'),
              onHorizontalDragStart: _onStart,
              onHorizontalDragUpdate: _onUpdate,
              onHorizontalDragEnd: _onEnd,
              onHorizontalDragCancel: _onCancel,
              child: RepaintBoundary(child: widget.cardBuilder(top)),
            ),
          );
    final behind = <Widget>[
      for (var i = 1; i < cards.length && i < 4; i++)
        i == 1
            ? IgnorePointer(
                key: ValueKey('behind-${cards[i].payment.id}'),
                child: ExcludeSemantics(
                  child: RepaintBoundary(child: widget.cardBuilder(cards[i])),
                ),
              )
            : const _CardEdge(),
    ];
    final leaving = [
      for (final l in _leaving)
        (
          l,
          IgnorePointer(
            child: ExcludeSemantics(
              child: RepaintBoundary(child: widget.cardBuilder(l.card)),
            ),
          ),
        ),
    ];

    return LayoutBuilder(
      builder: (context, box) {
        _width = box.maxWidth;
        final height = box.maxHeight - SwipeMotion.peek * 2;
        return AnimatedBuilder(
          animation: Listenable.merge([
            _x,
            _lag,
            _pop,
            for (final l in _leaving) l.x,
          ]),
          builder: (context, _) {
            final x = _x.value;
            final pulled = SwipeMotion.pull * _progress(x);
            final lag = _lag.value;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                for (var i = behind.length; i >= 1; i--)
                  if (i + lag - pulled < 3)
                    _place(
                      key: ValueKey('slot-${cards[i].payment.id}'),
                      height: height,
                      x: 0,
                      depth: i + lag - pulled,
                      child: behind[i - 1],
                    ),
                if (topChild != null)
                  _place(
                    key: ValueKey('slot-${top!.payment.id}'),
                    height: height,
                    x: x,
                    depth: math.max(lag, 0),
                    child: _withOverlay(
                      topChild,
                      x: (x > 0) == _side ? x : 0,
                      past: _past,
                      pop: _pop.value,
                    ),
                  ),
                for (final (l, child) in leaving)
                  _place(
                    key: ValueKey('leaving-${l.card.payment.id}'),
                    height: height,
                    x: l.x.value,
                    depth: 0,
                    child: _withOverlay(
                      child,
                      x: l.x.value,
                      past: true,
                      pop: 0,
                      save: l.save,
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _place({
    required Key key,
    required double height,
    required double x,
    required double depth,
    required Widget child,
  }) {
    final d = depth.clamp(0.0, 3.0);
    // Always the same chain of widgets, so a frame never remounts the card.
    return Positioned(
      key: key,
      top: 0,
      left: 0,
      right: 0,
      child: Opacity(
        // The fourth card fades in as it takes the third place.
        opacity: d > 2 ? (3 - d).clamp(0.0, 1.0) : 1,
        child: Transform.translate(
          offset: Offset(x * _width, SwipeMotion.peek * d),
          child: Transform.rotate(
            angle: x * SwipeMotion.maxAngle,
            alignment: SwipeMotion.pivot,
            child: Transform.scale(
              scale: 1 - SwipeMotion.behindScale * d,
              alignment: Alignment.bottomCenter,
              child: SizedBox(height: height, child: child),
            ),
          ),
        ),
      ),
    );
  }

  Widget _withOverlay(
    Widget card, {
    required double x,
    required bool past,
    required double pop,
    bool? save,
  }) {
    final t = _progress(x);
    return Stack(
      fit: StackFit.passthrough,
      children: [
        card,
        Positioned.fill(
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: t == 0
                  ? const SizedBox.shrink()
                  : _ActionOverlay(
                      key: ValueKey(
                        (save ?? x > 0) ? 'swipe-save' : 'swipe-not-a-payment',
                      ),
                      save: save ?? x > 0,
                      t: t,
                      past: past,
                      pop: pop,
                      label: (save ?? x > 0)
                          ? widget.saveLabel
                          : widget.notAPaymentLabel,
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The action colour over the card, with its icon and big label in the top
/// corner the card is heading for.
class _ActionOverlay extends StatelessWidget {
  const _ActionOverlay({
    super.key,
    required this.save,
    required this.t,
    required this.past,
    required this.pop,
    required this.label,
  });

  final bool save;

  /// 0 at rest, 1 at the threshold.
  final double t;
  final bool past;

  /// 0 → 1 once when the drag passes the threshold.
  final double pop;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Not a payment is not destructive: a calm dark grey, never red.
    final color = save
        ? c.bgPrimary
        : (dark ? DarkSpectrum.gray40 : LightSpectrum.gray80);
    final ink = Colors.white.withValues(alpha: Curves.easeOut.transform(t));
    final bump = 1 + 0.18 * math.sin(math.pi * pop);
    final align = save ? Alignment.topLeft : Alignment.topRight;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: SwipeMotion.overlayAlpha * t),
        borderRadius: BorderRadius.circular(AppRadius.cardLarge),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s24),
        child: Align(
          alignment: align,
          child: Transform.scale(
            scale: 0.8 + 0.2 * t,
            alignment: align,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: save
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.end,
              children: [
                Transform.scale(
                  scale: bump,
                  child: Container(
                    width: AppSpace.s56,
                    height: AppSpace.s56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: past ? ink : null,
                      border: past
                          ? null
                          : Border.all(color: ink, width: AppSpace.s2 + 1),
                    ),
                    child: Icon(
                      save ? PhosphorIconsBold.check : PhosphorIconsBold.x,
                      size: AppSize.iconL - 4,
                      color: past ? color : ink,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpace.s12),
                // Narrow, so a long label wraps and stays on screen.
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 160),
                  child: Text(
                    label,
                    textAlign: save ? TextAlign.start : TextAlign.end,
                    style: AppText.title1.copyWith(color: ink),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The edge of a waiting card deeper in the stack.
class _CardEdge extends StatelessWidget {
  const _CardEdge();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.bg,
        borderRadius: BorderRadius.circular(AppRadius.cardLarge),
        border: Border.all(color: c.line),
      ),
    );
  }
}
