import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/ui.dart';
import 'payment_apps_controller.dart';
import '../../../../core/utils/focus.dart';

/// Payment apps (BR-CAP-01): BoLui reads notifications only from the ticked apps.
class PaymentAppsScreen extends ConsumerWidget {
  const PaymentAppsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final state = ref.watch(paymentAppsControllerProvider);
    final controller = ref.read(paymentAppsControllerProvider.notifier);
    final apps = state.apps;
    const pill = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
      borderSide: BorderSide.none,
    );
    return Scaffold(
      appBar: const AppTopBar(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              AppSpace.s8,
              AppSpace.gutter,
              AppSpace.s16,
            ),
            child: FlowHeader(
              title: l.paymentAppsTitle,
              body: state.selected.isEmpty
                  ? l.paymentAppsNone
                  : l.paymentAppsBody,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              0,
              AppSpace.gutter,
              AppSpace.s8,
            ),
            child: TextField(
              onTapOutside: unfocusOnTapOutside,
              key: const Key('apps-search'),
              style: AppText.body.copyWith(color: c.fg),
              decoration: InputDecoration(
                hintText: l.paymentAppsSearch,
                hintStyle: AppText.body.copyWith(color: c.fgMuted),
                filled: true,
                fillColor: c.bgAlternate,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: AppSpace.s12,
                ),
                border: pill,
                enabledBorder: pill,
                focusedBorder: pill,
                prefixIcon: Icon(
                  PhosphorIconsRegular.magnifyingGlass,
                  size: AppSize.iconS + 4,
                  color: c.fgMuted,
                ),
              ),
              onChanged: controller.setQuery,
            ),
          ),
          Expanded(
            child: apps == null
                ? ListView(
                    children: const [
                      SkeletonListCell(),
                      SkeletonListCell(),
                      SkeletonListCell(),
                    ],
                  )
                : state.shown.isEmpty
                ? Center(
                    child: SingleChildScrollView(
                      child: EmptyState(
                        icon: PhosphorIconsRegular.magnifyingGlass,
                        title: l.paymentAppsEmpty,
                      ),
                    ),
                  )
                : ListView(
                    children: [
                      for (final a in state.shown)
                        ListCell.toggle(
                          key: Key('app-${a.packageName}'),
                          media: a.icon == null
                              ? const IconCircle(
                                  PhosphorIconsRegular.squaresFour,
                                )
                              : ClipOval(
                                  child: Image.memory(
                                    a.icon!,
                                    width: AppSize.media,
                                    height: AppSize.media,
                                    fit: BoxFit.cover,
                                    gaplessPlayback: true,
                                  ),
                                ),
                          title: a.label,
                          description: a.packageName,
                          value: state.selected.contains(a.packageName),
                          onChanged: (_) => controller.toggle(a.packageName),
                        ),
                    ],
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter,
                AppSpace.s12,
                AppSpace.gutter,
                AppSpace.s16,
              ),
              child: PrimaryButton(
                key: const Key('apps-save'),
                label: l.save,
                onPressed: apps == null
                    ? null
                    : () async {
                        await controller.save();
                        if (!context.mounted) return;
                        showToast(
                          context,
                          l.paymentAppsSaved,
                          icon: PhosphorIconsFill.checkCircle,
                        );
                        await Navigator.of(context).maybePop(true);
                      },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
