import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/budget/presentation/widgets/home_plan_card.dart';

/// Slots other features fill without the host screen importing them (TR-ARC-04).

/// Home: this month's 50/30/20 card (spec 10.1), from the budget feature.
/// Null shows nothing.
final homePlanCardSlotProvider = Provider<WidgetBuilder?>(
  (ref) =>
      (_) => const HomePlanCard(),
);
