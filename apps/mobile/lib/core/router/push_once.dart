import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

extension PushOnceRouter on GoRouter {
  /// Pushes [location] unless it is already the page on top. Two taps that
  /// land before the next frame, or the same notification tapped twice,
  /// would otherwise stack the same screen twice. Null when nothing was
  /// pushed.
  Future<T?>? pushOnce<T extends Object?>(String location) {
    if (state.uri.toString() == location) return null;
    return push<T>(location);
  }
}

extension PushOnceContext on BuildContext {
  /// [PushOnceRouter.pushOnce] on the router of this context.
  Future<T?>? pushOnce<T extends Object?>(String location) =>
      GoRouter.of(this).pushOnce<T>(location);
}
