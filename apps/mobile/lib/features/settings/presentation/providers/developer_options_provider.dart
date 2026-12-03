import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';

abstract final class DeveloperOptionsKeys {
  static const on = 'developer_options_on';
}

/// Settings → Developer options: hidden until the version in About is
/// tapped 7 times. Kept in shared_preferences.
class DeveloperOptionsController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async =>
      await ref.watch(prefsProvider).getBool(DeveloperOptionsKeys.on) ?? false;

  Future<void> set(bool on) async {
    state = AsyncData(on);
    await ref.read(prefsProvider).setBool(DeveloperOptionsKeys.on, on);
  }
}

final developerOptionsProvider =
    AsyncNotifierProvider<DeveloperOptionsController, bool>(
      DeveloperOptionsController.new,
    );
