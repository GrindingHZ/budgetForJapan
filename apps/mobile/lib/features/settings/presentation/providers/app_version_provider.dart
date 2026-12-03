import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';

/// The installed version name ("0.1.0"), or "—" when the platform can't say.
final appVersionProvider = FutureProvider.autoDispose<String>((ref) async {
  try {
    return await ref.watch(deviceControlProvider).versionName();
  } catch (_) {
    return '—';
  }
});
