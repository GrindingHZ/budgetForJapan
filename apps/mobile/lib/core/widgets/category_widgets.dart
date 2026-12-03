import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../features/categories/domain/entities/category.dart';
import '../l10n/l10n.dart';
import '../theme/tokens.dart';
import 'ui/ui.dart';

/// The icon of a category: by its canonical id (a custom one that "works
/// like" a default borrows that icon), else a tag.
IconData categoryIcon(Category? category) {
  if (category == null) return PhosphorIconsRegular.question;
  return switch (category.canonicalId ?? category.id) {
    'food' => PhosphorIconsRegular.forkKnife,
    'groceries' => PhosphorIconsRegular.shoppingCart,
    'transport' => PhosphorIconsRegular.bus,
    'bills' => PhosphorIconsRegular.receipt,
    'shopping' => PhosphorIconsRegular.shoppingBag,
    'savings' => PhosphorIconsRegular.piggyBank,
    'other' => PhosphorIconsRegular.dotsThreeCircle,
    'income' => PhosphorIconsRegular.wallet,
    'refund' => PhosphorIconsRegular.arrowCounterClockwise,
    _ => PhosphorIconsRegular.tag,
  };
}

/// The colour of a category (grey when there is none).
Color categoryColor(Category? category) =>
    colorFromHex(category?.colorHex ?? Uncategorized.colorHex);

/// A category's icon in a circle tinted with its colour.
class CategoryIcon extends StatelessWidget {
  const CategoryIcon({super.key, this.category, this.size = AppSize.media});

  final Category? category;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (category == null) return IconCircle(categoryIcon(null), size: size);
    final base = categoryColor(category);
    // Category colours are tuned for white; lift them so they read on black.
    final dark = Theme.of(context).brightness == Brightness.dark;
    return IconCircle.category(
      categoryIcon(category),
      tint: dark ? Color.lerp(base, Colors.white, 0.3)! : base,
      size: size,
    );
  }
}

/// A small round colour mark of a category.
class CategoryDot extends StatelessWidget {
  const CategoryDot({super.key, this.category, this.size = 10});

  final Category? category;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: categoryColor(category),
      shape: BoxShape.circle,
    ),
  );
}

/// The full category sheet: most used first, then all of the type (BR-SUG-01).
/// Returns the picked id, or [CategorySheet.none] for "No category".
class CategorySheet extends StatelessWidget {
  const CategorySheet({
    super.key,
    required this.categories,
    required this.mostUsedIds,
    this.selectedId,
  });

  static const none = '';

  final List<Category> categories;
  final List<String> mostUsedIds;
  final String? selectedId;

  static Future<String?> show(
    BuildContext context, {
    required List<Category> categories,
    List<String> mostUsedIds = const [],
    String? selectedId,
  }) => showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => CategorySheet(
      categories: categories,
      mostUsedIds: mostUsedIds,
      selectedId: selectedId,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final byId = {for (final c in categories) c.id: c};
    final top = [
      for (final id in mostUsedIds)
        if (byId[id] != null) byId[id]!,
    ];
    Widget check(bool on) => on
        ? Icon(
            PhosphorIconsBold.check,
            size: AppSize.iconM - 4,
            color: c.fgPrimary,
          )
        : const SizedBox.shrink();
    Widget tile(Category cat) => ListCell(
      key: Key('category-${cat.id}'),
      media: CategoryIcon(category: cat),
      title: cat.name,
      end: check(cat.id == selectedId),
      onTap: () => Navigator.of(context).pop(cat.id),
    );
    const header = EdgeInsets.fromLTRB(
      AppSpace.gutter,
      AppSpace.s16,
      AppSpace.gutter,
      AppSpace.s4,
    );
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.only(bottom: AppSpace.s24),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
            child: Text(
              l.categorySheetTitle,
              style: AppText.title3.copyWith(color: c.fg),
            ),
          ),
          if (top.isNotEmpty) ...[
            _Header(l.mostUsed, padding: header),
            ...top.map(tile),
          ],
          _Header(l.allCategoriesLabel, padding: header),
          ...categories.map(tile),
          ListCell(
            media: const CategoryIcon(),
            title: l.noCategory,
            end: check(selectedId == null),
            onTap: () => Navigator.of(context).pop(none),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text, {required this.padding});

  final String text;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Text(
      text,
      style: AppText.label1.copyWith(color: context.colors.fgMuted),
    ),
  );
}
