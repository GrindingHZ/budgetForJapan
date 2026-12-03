import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/config/constants.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/bucket_widgets.dart';
import '../../../../core/widgets/ui/ui.dart';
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
  }) {
    final l = context.l10n;
    return showAppBottomSheet<CategoryEdit>(
      context: context,
      title: category == null ? l.addCategory : l.editCategory,
      builder: (_) => CategoryEditSheet(
        category: category,
        initialType: initialType,
        categories: categories,
      ),
    );
  }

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
    final c = context.colors;
    final editing = _editing;
    final error = _touched ? _error : null;
    final linkable = editing == null || CategoryRules.canLinkWorksLike(editing);
    final options = CategoryRules.worksLikeOptions(_type, widget.categories);
    Widget pad(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
      child: child,
    );
    Widget label(String text) => pad(
      Padding(
        padding: const EdgeInsets.only(bottom: AppSpace.s8),
        child: Text(text, style: AppText.label1.copyWith(color: c.fg)),
      ),
    );
    Widget caption(String text) => pad(
      Padding(
        padding: const EdgeInsets.only(top: AppSpace.s8),
        child: Text(text, style: AppText.legal.copyWith(color: c.fgMuted)),
      ),
    );
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          pad(
            AppTextField(
              key: const Key('category-name'),
              label: l.fieldName,
              controller: _name,
              autofocus: editing == null,
              textInputAction: TextInputAction.done,
              inputFormatters: [
                LengthLimitingTextInputFormatter(AppConstants.categoryNameMax),
              ],
              error: error == null ? null : categoryNameErrorText(l, error),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _save(),
            ),
          ),
          if (editing == null) ...[
            const SizedBox(height: AppSpace.s24),
            label(l.fieldType),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.gutter - AppSpace.s4,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: SegmentedTabs<PaymentType>(
                  key: const Key('category-type'),
                  segments: {
                    PaymentType.spent: l.spent,
                    PaymentType.received: l.received,
                  },
                  selected: _type,
                  onChanged: (t) => setState(() {
                    _type = t;
                    _worksLike = null; // BR-CAT-01: a link is for one type.
                  }),
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpace.s24),
          if (_type == PaymentType.spent) ...[
            label(l.fieldBucket),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.gutter - AppSpace.s4,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: SegmentedTabs<Bucket>(
                  key: const Key('category-bucket'),
                  segments: {for (final b in Bucket.values) b: b.label(l)},
                  selected: _bucket,
                  onChanged: (b) => setState(() => _bucket = b),
                ),
              ),
            ),
            caption(l.bucketAllMonths),
          ] else
            ListCell.toggle(
              key: const Key('category-income'),
              media: const IconCircle(PhosphorIconsRegular.wallet),
              title: l.countsAsIncome,
              description: l.countsAsIncomeHint,
              value: _income,
              onChanged: (v) => setState(() => _income = v),
            ),
          if (linkable) ...[
            const SizedBox(height: AppSpace.s24),
            label(l.worksLike),
            pad(
              DropdownButtonFormField<String?>(
                key: const Key('category-works-like'),
                isExpanded: true,
                initialValue: _worksLike,
                icon: Icon(
                  PhosphorIconsRegular.caretDown,
                  size: AppSize.iconS + 2,
                  color: c.fgMuted,
                ),
                borderRadius: BorderRadius.circular(AppRadius.input),
                style: AppText.body.copyWith(color: c.fg),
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
            ),
            caption(l.worksLikeHint),
          ] else ...[
            const SizedBox(height: AppSpace.s16),
            caption(l.defaultCategoryNote),
          ],
          const SizedBox(height: AppSpace.s32),
          pad(
            PrimaryButton(
              key: const Key('category-save'),
              label: l.save,
              onPressed: _save,
            ),
          ),
          if (editing != null && CategoryRules.canArchive(editing)) ...[
            const SizedBox(height: AppSpace.s12),
            pad(
              SecondaryButton(
                key: const Key('category-archive'),
                label: l.archive,
                destructive: true,
                onPressed: _archive,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
