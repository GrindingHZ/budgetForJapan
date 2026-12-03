import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/budget/presentation/widgets/home_plan_card.dart';
import '../../features/feed/presentation/widgets/home_feed_section.dart';
import '../../features/insights/presentation/widgets/home_insight_card.dart';
import '../../features/update/presentation/widgets/update_banner.dart';

/// Slots other features fill without the host screen importing them (TR-ARC-04).

/// Home: this month's 50/30/20 card (spec 10.1), from the budget feature.
/// Null shows nothing.
final homePlanCardSlotProvider = Provider<WidgetBuilder?>(
  (ref) =>
      (_) => const HomePlanCard(),
);

/// Home: "Update available" (TR-UPD-01), from the update feature. It also
/// runs the once-a-day manifest check. Null shows nothing.
final homeUpdateBannerSlotProvider = Provider<WidgetBuilder?>(
  (ref) =>
      (_) => const UpdateBanner(),
);

/// Home: "Your October summary is ready" (spec 9), from the insights feature.
/// Null shows nothing.
final homeInsightSlotProvider = Provider<WidgetBuilder?>(
  (ref) =>
      (_) => const HomeInsightCard(),
);

/// Home, at the bottom: the newest posts with See all (the feed feature).
/// Null shows nothing.
final homeFeedSlotProvider = Provider<WidgetBuilder?>(
  (ref) =>
      (_) => const HomeFeedSection(),
);
