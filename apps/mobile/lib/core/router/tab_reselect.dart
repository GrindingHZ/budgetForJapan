import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/tokens.dart';

/// A tap on the nav item of the tab already open; [count] makes each tap new.
typedef TabReselection = ({int tab, int count});

class TabReselect extends Notifier<TabReselection?> {
  @override
  TabReselection? build() => null;

  void reselect(int tab) => state = (tab: tab, count: (state?.count ?? 0) + 1);
}

final tabReselectProvider = NotifierProvider<TabReselect, TabReselection?>(
  TabReselect.new,
);

/// The root screen of shell tab [tab]. Tapping the open tab again scrolls
/// its lists to the top (iOS, Instagram). The lists are the tab's vertical
/// scroll views, which use the route's [PrimaryScrollController].
class TabRoot extends ConsumerWidget {
  const TabRoot({super.key, required this.tab, required this.child});

  final int tab;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(tabReselectProvider, (_, next) {
      if (next?.tab == tab) scrollToTop(context);
    });
    return child;
  }

  static void scrollToTop(BuildContext context) {
    final controller = PrimaryScrollController.maybeOf(context);
    if (controller == null) return;
    final instant = MediaQuery.disableAnimationsOf(context);
    for (final p in controller.positions.toList()) {
      final top = p.minScrollExtent;
      if (p.pixels <= top) continue;
      if (instant) {
        p.jumpTo(top);
      } else {
        p.animateTo(top, duration: AppMotion.slow2, curve: AppMotion.global);
      }
    }
  }
}
