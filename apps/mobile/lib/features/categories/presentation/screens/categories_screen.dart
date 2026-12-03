import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/bucket_widgets.dart';
import '../../../../core/widgets/category_widgets.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../payments/domain/entities/payment_type.dart';
import '../../domain/entities/category.dart';
import '../../domain/rules/category_rules.dart';
import '../providers/category_settings_controller.dart';
import '../widgets/bucket_pill.dart';
import '../widgets/category_edit_sheet.dart';

/// Settings → Categories and buckets (spec 5.1, BR-CAT-01…05): the categories
/// per type, the bucket of each Spent one (it applies to all months), Counts as
/// income of each Received one, add, rename, archive and "Works like…".
class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final async = ref.watch(categoriesProvider);
    return Scaffold(
      // Text is typed in sheets, which lift themselves over the keyboard.
      resizeToAvoidBottomInset: false,
      appBar: AppTopBar(
        action: TopBarPill(
          key: const Key('category-add'),
          icon: PhosphorIconsBold.plus,
          label: l.add,
          onTap: () => _add(context, ref),
        ),
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: EmptyState(
            icon: PhosphorIconsRegular.warningCircle,
            title: l.activityLoadFailedTitle,
            body: l.loadFailed,
          ),
        ),
        data: (all) => _List(all: all),
      ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final all = ref.read(categoriesProvider).value ?? const <Category>[];
    final edit = await CategoryEditSheet.show(context, categories: all);
    if (edit == null || !context.mounted) return;
    final added = await ref.read(categorySettingsControllerProvider).add(edit);
    if (!context.mounted) return;
    showToast(
      context,
      context.l10n.categoryAdded(added.name),
      icon: PhosphorIconsFill.checkCircle,
    );
  }
}

class _List extends StatelessWidget {
  const _List({required this.all});

  final List<Category> all;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    List<Category> of(PaymentType type) => [
      for (final cat in all)
        if (cat.type == type && !cat.archived) cat,
    ];
    final archived = [
      for (final cat in all)
        if (cat.archived) cat,
    ];
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpace.s32),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.gutter,
            AppSpace.s8,
            AppSpace.gutter,
            0,
          ),
          child: FlowHeader(
            title: l.settingsCategories,
            body: l.bucketAllMonths,
          ),
        ),
        SectionHeader(title: l.spent),
        for (final cat in of(PaymentType.spent))
          _CategoryTile(category: cat, all: all),
        SectionHeader(title: l.received),
        for (final cat in of(PaymentType.received))
          _CategoryTile(category: cat, all: all),
        if (archived.isNotEmpty) ...[
          SectionHeader(title: l.archivedLabel),
          for (final cat in archived) _CategoryTile(category: cat, all: all),
        ],
      ],
    );
  }
}

class _CategoryTile extends ConsumerWidget {
  const _CategoryTile({required this.category, required this.all});

  final Category category;
  final List<Category> all;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final cat = category;
    final controller = ref.read(categorySettingsControllerProvider);
    final linked = !cat.isDefault && cat.canonicalId != null
        ? all
              .where((d) => d.isDefault && d.canonicalId == cat.canonicalId)
              .firstOrNull
        : null;
    final description = [
      if (cat.archived) cat.type == PaymentType.spent ? l.spent : l.received,
      if (!cat.archived && cat.type == PaymentType.received)
        cat.countsAsIncome ? l.countsAsIncome : l.notIncome,
      if (linked != null) l.worksLikeValue(linked.name),
    ].join(' · ');

    Widget? end;
    if (cat.archived) {
      end = TertiaryButton(
        key: Key('restore-${cat.id}'),
        label: l.restore,
        compact: true,
        onPressed: () => controller.restore(cat),
      );
    } else if (CategoryRules.canMoveBucket(cat)) {
      final bucket = cat.bucket ?? Bucket.wants;
      end = PopupMenuButton<Bucket>(
        key: Key('bucket-menu-${cat.id}'),
        tooltip: l.fieldBucket,
        initialValue: bucket,
        onSelected: (b) => controller.setBucket(cat, b),
        itemBuilder: (_) => [
          for (final b in Bucket.values)
            PopupMenuItem(
              key: Key('bucket-option-${b.name}'),
              value: b,
              child: Row(
                children: [
                  Container(
                    width: AppSpace.s8,
                    height: AppSpace.s8,
                    decoration: BoxDecoration(
                      color: b.color(c),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: AppSpace.s12),
                  Text(b.label(l)),
                ],
              ),
            ),
        ],
        child: BucketPill(bucket: bucket, dropdown: true),
      );
    } else if (CategoryRules.canToggleIncome(cat)) {
      end = Switch(
        key: Key('income-${cat.id}'),
        value: cat.countsAsIncome,
        onChanged: (v) => controller.setCountsAsIncome(cat, v),
      );
    }

    return ListCell(
      key: Key('category-${cat.id}'),
      media: Opacity(
        opacity: cat.archived ? 0.5 : 1,
        child: CategoryIcon(category: cat),
      ),
      title: cat.name,
      description: description.isEmpty ? null : description,
      end: end,
      onTap: cat.archived ? null : () => _edit(context, ref),
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref) async {
    final edit = await CategoryEditSheet.show(
      context,
      category: category,
      categories: all,
    );
    if (edit == null || !context.mounted) return;
    await ref.read(categorySettingsControllerProvider).apply(category, edit);
    if (!context.mounted || !edit.archive) return;
    showToast(context, context.l10n.categoryArchived(category.name));
  }
}
