import 'package:flutter/material.dart';

import '../../../../core/config/constants.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/bucket_widgets.dart';
import '../../../payments/domain/entities/payment_type.dart';
import '../../domain/entities/category.dart';
import '../../domain/rules/category_rules.dart';

/// What the sheet asks the screen to write.
class CategoryEdit {
  const CategoryEdit({
    required this.name,
    required this.type,
    this.bucket,
    this.countsAsIncome = false,
    this.worksLike,
    this.archive = false,
  });

  final String name;
  final PaymentType type;
  final Bucket? bucket;
  final bool countsAsIncome;
  final String? worksLike;

  /// Archive (true) the custom category being edited.
  final bool archive;
}

/// The localized words of a [CategoryNameError] (BR-CAT-04).
String categoryNameErrorText(AppLocalizations l, CategoryNameError e) =>
    switch (e) {
      CategoryNameError.empty => l.categoryNameEmpty,
      CategoryNameError.tooLong => l.categoryNameTooLong(
        AppConstants.categoryNameMax,
      ),
      CategoryNameError.taken => l.categoryNameTaken,
    };

/// Add or edit one category (BR-CAT-02…05): name, type (add only), bucket
/// (Spent), Counts as income (Received), "Works like…" (custom only) and
/// Archive (custom only).
class CategoryEditSheet extends StatefulWidget {
  const CategoryEditSheet({
    super.key,
    this.category,
    this.initialType = PaymentType.spent,
    required this.categories,
  });

  /// Null to add a new category.
  final Category? category;
  final PaymentType initialType;

  /// Every category that is not deleted (for the name check and Works like).
  final List<Category> categories;

  static Future<CategoryEdit?> show(
    BuildContext context, {
    Category? category,
    PaymentType initialType = PaymentType.spent,
    required List<Category> categories,
  }) => showModalBottomSheet<CategoryEdit>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => CategoryEditSheet(
      category: category,
      initialType: initialType,
      categories: categories,
    ),
  );

  @override
  State<CategoryEditSheet> createState() => _CategoryEditSheetState();
}

class _CategoryEditSheetState extends State<CategoryEditSheet> {
  late final TextEditingController _name;
  late PaymentType _type;
  late Bucket _bucket;
  late bool _income;
  String? _worksLike;
  bool _touched = false;

  Category? get _editing => widget.category;

  @override
  void initState() {
    super.initState();
    final c = _editing;
    _name = TextEditingController(text: c?.name ?? '');
    _type = c?.type ?? widget.initialType;
    _bucket = c?.bucket ?? Bucket.wants;
    _income = c?.countsAsIncome ?? true;
    _worksLike = c == null || c.isDefault ? null : c.canonicalId;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  CategoryNameError? get _error => CategoryRules.validateName(
    _name.text,
    type: _type,
    existing: widget.categories,
    excludeId: _editing?.id,
  );

  void _save() {
    setState(() => _touched = true);
    if (_error != null) return;
    Navigator.pop(
      context,
      CategoryEdit(
        name: CategoryRules.cleanName(_name.text),
        type: _type,
        bucket: _type == PaymentType.spent ? _bucket : null,
        countsAsIncome: _type == PaymentType.received && _income,
        worksLike: _worksLike,
      ),
    );
  }

  void _archive() {
    final c = _editing!;
    Navigator.pop(
      context,
      CategoryEdit(name: c.name, type: c.type, archive: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final editing = _editing;
    final error = _touched ? _error : null;
    final linkable = editing == null || CategoryRules.canLinkWorksLike(editing);
    final options = CategoryRules.worksLikeOptions(_type, widget.categories);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        BoLuiSpace.m,
        0,
        BoLuiSpace.m,
        MediaQuery.viewInsetsOf(context).bottom + BoLuiSpace.m,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              editing == null ? l.addCategory : l.editCategory,
              style: BoLuiType.title,
            ),
            const SizedBox(height: BoLuiSpace.m),
            TextField(
              key: const Key('category-name'),
              controller: _name,
              autofocus: editing == null,
              maxLength: AppConstants.categoryNameMax,
              decoration: InputDecoration(
                labelText: l.fieldName,
                errorText: error == null
                    ? null
                    : categoryNameErrorText(l, error),
              ),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _save(),
            ),
            if (editing == null) ...[
              const SizedBox(height: BoLuiSpace.s),
              SegmentedButton<PaymentType>(
                key: const Key('category-type'),
                segments: [
                  ButtonSegment(value: PaymentType.spent, label: Text(l.spent)),
                  ButtonSegment(
                    value: PaymentType.received,
                    label: Text(l.received),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (s) => setState(() {
                  _type = s.first;
                  _worksLike = null; // BR-CAT-01: a link is for one type.
                }),
              ),
            ],
            const SizedBox(height: BoLuiSpace.m),
            if (_type == PaymentType.spent) ...[
              Text(l.fieldBucket, style: BoLuiType.label),
              const SizedBox(height: BoLuiSpace.xs),
              SegmentedButton<Bucket>(
                key: const Key('category-bucket'),
                showSelectedIcon: false,
                segments: [
                  for (final b in Bucket.values)
                    ButtonSegment(
                      value: b,
                      label: Text(b.label(l), key: Key('bucket-${b.name}')),
                    ),
                ],
                selected: {_bucket},
                onSelectionChanged: (s) => setState(() => _bucket = s.first),
              ),
              const SizedBox(height: BoLuiSpace.xs),
              Text(
                l.bucketAllMonths,
                style: BoLuiType.caption.copyWith(color: c.muted),
              ),
            ] else
              SwitchListTile(
                key: const Key('category-income'),
                contentPadding: EdgeInsets.zero,
                title: Text(l.countsAsIncome),
                subtitle: Text(l.countsAsIncomeHint, style: BoLuiType.caption),
                value: _income,
                onChanged: (v) => setState(() => _income = v),
              ),
            if (linkable) ...[
              const SizedBox(height: BoLuiSpace.m),
              DropdownButtonFormField<String?>(
                key: const Key('category-works-like'),
                isExpanded: true,
                initialValue: _worksLike,
                decoration: InputDecoration(labelText: l.worksLike),
                items: [
                  DropdownMenuItem<String?>(
                    value: null,
                    child: Text(
                      l.worksLikeNone,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  for (final o in options)
                    DropdownMenuItem<String?>(
                      value: o.canonicalId,
                      child: Text(o.name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (v) => setState(() => _worksLike = v),
              ),
              const SizedBox(height: BoLuiSpace.xs),
              Text(
                l.worksLikeHint,
                style: BoLuiType.caption.copyWith(color: c.muted),
              ),
            ] else ...[
              const SizedBox(height: BoLuiSpace.m),
              Text(
                l.defaultCategoryNote,
                style: BoLuiType.caption.copyWith(color: c.muted),
              ),
            ],
            const SizedBox(height: BoLuiSpace.l),
            FilledButton(
              key: const Key('category-save'),
              onPressed: _save,
              child: Text(l.save),
            ),
            if (editing != null && CategoryRules.canArchive(editing)) ...[
              const SizedBox(height: BoLuiSpace.s),
              OutlinedButton(
                key: const Key('category-archive'),
                style: OutlinedButton.styleFrom(foregroundColor: c.danger),
                onPressed: _archive,
                child: Text(l.archive),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
