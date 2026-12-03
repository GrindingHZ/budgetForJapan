import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/entities/update_state.dart';
import '../providers/update_providers.dart';

/// Home: "Update available" (TR-UPD-01). Also runs the automatic check when
/// Home opens and when the app comes back to the front; the schedule keeps
/// it to once a day.
class UpdateBanner extends ConsumerStatefulWidget {
  const UpdateBanner({super.key});

  @override
  ConsumerState<UpdateBanner> createState() => _UpdateBannerState();
}

class _UpdateBannerState extends ConsumerState<UpdateBanner> {
  AppLifecycleListener? _lifecycle;

  void _autoCheck() {
    if (!mounted) return;
    ref.read(updateRepositoryProvider).check(manual: false);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _autoCheck());
    _lifecycle = AppLifecycleListener(onResume: _autoCheck);
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(updateStateProvider);
    final update = switch (state) {
      UpdateAvailable(:final update) => update,
      UpdateDownloading(:final update) => update,
      UpdateInstalling(:final update) => update,
      UpdateFailed(:final retry?) => retry,
      _ => null,
    };
    if (update == null) return const SizedBox.shrink();
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s16),
      child: PromoCard(
        key: const Key('home-update-banner'),
        title: l.updateBanner(update.versionName),
        actionLabel: l.updateBannerAction,
        illustration: BoLuiIllustration.update,
        onAction: () => context.pushOnce(Routes.updates),
      ),
    );
  }
}
