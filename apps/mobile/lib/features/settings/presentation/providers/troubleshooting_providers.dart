import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';

/// The background facts Troubleshooting and onboarding show (BR-BG-02/03).
class BackgroundFacts {
  const BackgroundFacts({
    required this.batteryUnrestricted,
    required this.xiaomi,
  });

  final bool batteryUnrestricted;
  final bool xiaomi;
}

final backgroundFactsProvider = FutureProvider.autoDispose<BackgroundFacts>((
  ref,
) async {
  final listener = ref.watch(listenerControlProvider);
  bool battery;
  bool xiaomi;
  try {
    battery = await listener.isBatteryOptimizationIgnored();
  } catch (_) {
    battery = false;
  }
  try {
    xiaomi = await listener.isXiaomiFamily();
  } catch (_) {
    xiaomi = false;
  }
  return BackgroundFacts(batteryUnrestricted: battery, xiaomi: xiaomi);
});
