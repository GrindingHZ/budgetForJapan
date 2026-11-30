import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Slots other features fill without the host screen importing them (TR-ARC-04).

/// Home: this month's 50/30/20 card (spec 10.1). The budget feature overrides
/// this provider's body to return its card builder; null shows nothing.
final homePlanCardSlotProvider = Provider<WidgetBuilder?>((ref) => null);
