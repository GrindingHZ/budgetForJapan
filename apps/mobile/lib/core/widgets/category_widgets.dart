import 'package:flutter/material.dart';

import '../../features/categories/domain/entities/category.dart';
import '../l10n/l10n.dart';
import '../theme/tokens.dart';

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
      color: colorFromHex(category?.colorHex ?? Uncategorized.colorHex),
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
    builder: (_) => CategorySheet(
      categories: categories,
      mostUsedIds: mostUsedIds,
      selectedId: selectedId,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final byId = {for (final c in categories) c.id: c};
    final top = [
      for (final id in mostUsedIds)
        if (byId[id] != null) byId[id]!,
    ];
    Widget tile(Category c) => ListTile(
      key: Key('category-${c.id}'),
      leading: CategoryDot(category: c, size: 14),
      title: Text(c.name),
      trailing: c.id == selectedId ? const Icon(Icons.check) : null,
      onTap: () => Navigator.of(context).pop(c.id),
    );
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (context, scroll) => ListView(
        controller: scroll,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              BoLuiSpace.m,
              0,
              BoLuiSpace.m,
              BoLuiSpace.s,
            ),
            child: Text(l.categorySheetTitle, style: BoLuiType.title),
          ),
          if (top.isNotEmpty) ...[
            _Header(l.mostUsed),
            ...top.map(tile),
            const Divider(),
          ],
          _Header(l.allCategoriesLabel),
          ...categories.map(tile),
          ListTile(
            leading: const CategoryDot(size: 14),
            title: Text(l.noCategory),
            onTap: () => Navigator.of(context).pop(none),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      BoLuiSpace.m,
      BoLuiSpace.s,
      BoLuiSpace.m,
      BoLuiSpace.xs,
    ),
    child: Text(
      text,
      style: BoLuiType.label.copyWith(color: BoLuiColors.of(context).muted),
    ),
  );
}
