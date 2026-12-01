import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/bucket_widgets.dart';
import '../../../../core/widgets/category_widgets.dart';
import '../../../payments/domain/entities/payment_type.dart';
import '../../domain/entities/category.dart';
import '../../domain/rules/category_rules.dart';
import '../providers/category_settings_controller.dart';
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
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.settingsCategories),
          bottom: TabBar(
            tabs: [
              Tab(key: const Key('tab-spent'), text: l.spent),
              Tab(key: const Key('tab-received'), text: l.received),
            ],
          ),
        ),
        floatingActionButton: Builder(
          builder: (context) => FloatingActionButton.extended(
            key: const Key('category-add'),
            icon: const Icon(Icons.add),
            label: Text(l.addCategory),
            onPressed: () => _add(
              context,
              ref,
              DefaultTabController.of(context).index == 0
                  ? PaymentType.spent
                  : PaymentType.received,
            ),
          ),
        ),
        body: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(child: Text(l.loadFailed)),
          data: (all) => TabBarView(
            children: [
              _TypeList(type: PaymentType.spent, all: all),
              _TypeList(type: PaymentType.received, all: all),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _add(
    BuildContext context,
    WidgetRef ref,
    PaymentType type,
  ) async {
    final all = ref.read(categoriesProvider).value ?? const <Category>[];
    final edit = await CategoryEditSheet.show(
      context,
      initialType: type,
      categories: all,
    );
    if (edit == null || !context.mounted) return;
    final added = await ref.read(categorySettingsControllerProvider).add(edit);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(context.l10n.categoryAdded(added.name))),
      );
  }
}

class _TypeList extends ConsumerWidget {
  const _TypeList({required this.type, required this.all});

  final PaymentType type;
  final List<Category> all;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final active = [
      for (final cat in all)
        if (cat.type == type && !cat.archived) cat,
    ];
    final archived = [
      for (final cat in all)
        if (cat.type == type && cat.archived) cat,
    ];
    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        if (type == PaymentType.spent)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              BoLuiSpace.m,
              BoLuiSpace.m,
              BoLuiSpace.m,
              BoLuiSpace.s,
            ),
            child: Text(
              l.bucketAllMonths,
              style: BoLuiType.caption.copyWith(color: c.muted),
            ),
          ),
        for (final cat in active) _CategoryTile(category: cat, all: all),
        if (archived.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              BoLuiSpace.m,
              BoLuiSpace.l,
              BoLuiSpace.m,
              BoLuiSpace.s,
            ),
            child: Text(l.archivedLabel, style: BoLuiType.label),
          ),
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
    final c = BoLuiColors.of(context);
    final cat = category;
    final controller = ref.read(categorySettingsControllerProvider);
    final linked = !cat.isDefault && cat.canonicalId != null
        ? all
              .where((d) => d.isDefault && d.canonicalId == cat.canonicalId)
              .firstOrNull
        : null;
    final subtitle = [
      if (cat.type == PaymentType.received)
        cat.countsAsIncome ? l.countsAsIncome : l.notIncome,
      if (linked != null) l.worksLikeValue(linked.name),
    ].join(' · ');

    Widget? trailing;
    if (cat.archived) {
      trailing = TextButton(
        key: Key('restore-${cat.id}'),
        onPressed: () => controller.restore(cat),
        child: Text(l.restore),
      );
    } else if (CategoryRules.canMoveBucket(cat)) {
      final bucket = cat.bucket ?? Bucket.wants;
      trailing = PopupMenuButton<Bucket>(
        key: Key('bucket-menu-${cat.id}'),
        tooltip: l.fieldBucket,
        initialValue: bucket,
        onSelected: (b) => controller.setBucket(cat, b),
        itemBuilder: (_) => [
          for (final b in Bucket.values)
            PopupMenuItem(
              key: Key('bucket-option-${b.name}'),
              value: b,
              child: Text(b.label(l)),
            ),
        ],
        child: Chip(
          label: Text(bucket.label(l)),
          labelStyle: BoLuiType.label.copyWith(color: bucket.color(c)),
          side: BorderSide(color: bucket.color(c)),
        ),
      );
    } else if (CategoryRules.canToggleIncome(cat)) {
      trailing = Switch(
        key: Key('income-${cat.id}'),
        value: cat.countsAsIncome,
        onChanged: (v) => controller.setCountsAsIncome(cat, v),
      );
    }

    return ListTile(
      key: Key('category-${cat.id}'),
      leading: CategoryDot(category: cat, size: 14),
      title: Text(
        cat.name,
        style: cat.archived ? TextStyle(color: c.muted) : null,
      ),
      subtitle: subtitle.isEmpty ? null : Text(subtitle),
      trailing: trailing,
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
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(context.l10n.categoryArchived(category.name))),
      );
  }
}
