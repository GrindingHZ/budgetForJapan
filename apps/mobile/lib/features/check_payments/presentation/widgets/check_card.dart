import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/category_widgets.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../payments/domain/entities/payment_type.dart';
import '../../../suggestions/domain/suggestion_provider.dart';
import '../../domain/check_rules.dart' as rules;
import '../providers/check_payments_controller.dart';

/// What the card asks the screen to do when a field is tapped (BR-CHK-03).
class CheckCardActions {
  const CheckCardActions({
    required this.onType,
    required this.onAmount,
    required this.onShop,
    required this.onCategory,
    required this.onMoreCategories,
    required this.onDateTime,
    required this.onOwnTransfer,
    required this.onNote,
  });

  final ValueChanged<PaymentType> onType;
  final VoidCallback onAmount;
  final VoidCallback onShop;
  final ValueChanged<String?> onCategory;
  final VoidCallback onMoreCategories;
  final VoidCallback onDateTime;
  final ValueChanged<bool> onOwnTransfer;
  final VoidCallback onNote;
}

/// One waiting payment (BR-CHK-01): source app, time, amount, Spent/Received,
/// shop, category row with chips, own transfer and note.
class CheckCard extends StatelessWidget {
  const CheckCard({
    super.key,
    required this.card,
    required this.categories,
    required this.now,
    required this.actions,
    this.elevated = true,
  });

  final CheckCardView card;
  final Map<String, Category> categories;
  final DateTime now;
  final CheckCardActions actions;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final p = card.payment;
    final received = p.type == PaymentType.received;
    final shop = p.merchant?.trim() ?? '';
    final aiAmount = rules.aiAmountHint(p);
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(BoLuiSpace.cardRadius),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        boxShadow: elevated
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      padding: const EdgeInsets.all(BoLuiSpace.m + 4),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l.fromApp(card.appName),
                    style: BoLuiType.label.copyWith(color: c.muted),
                  ),
                ),
                InkWell(
                  key: const Key('card-datetime'),
                  onTap: actions.onDateTime,
                  child: Text(
                    DateLabels.dayTime(p.postTime, now: now),
                    style: BoLuiType.caption.copyWith(color: c.muted),
                  ),
                ),
              ],
            ),
            const SizedBox(height: BoLuiSpace.m),
            InkWell(
              key: const Key('card-amount'),
              onTap: actions.onAmount,
              child: Text(
                Money.signed(p.amount, received: received),
                style: BoLuiType.display.copyWith(
                  color: received ? c.received : c.spent,
                ),
              ),
            ),
            if (aiAmount != null)
              Text(
                l.aiReadAmount(Money.rm(aiAmount)),
                key: const Key('ai-amount-hint'),
                style: BoLuiType.caption.copyWith(color: c.muted),
              ),
            if (rules.mightNotBePayment(p))
              Text(
                l.aiMightNotBePayment,
                key: const Key('ai-not-payment-hint'),
                style: BoLuiType.caption.copyWith(color: c.muted),
              ),
            const SizedBox(height: BoLuiSpace.s),
            if (p.directionUnclear)
              Padding(
                padding: const EdgeInsets.only(bottom: BoLuiSpace.s),
                child: Text(
                  l.directionUnclear,
                  key: const Key('direction-unclear'),
                  style: BoLuiType.label.copyWith(color: c.warn),
                ),
              ),
            SegmentedButton<PaymentType>(
              key: const Key('card-type'),
              segments: [
                ButtonSegment(value: PaymentType.spent, label: Text(l.spent)),
                ButtonSegment(
                  value: PaymentType.received,
                  label: Text(l.received),
                ),
              ],
              emptySelectionAllowed: true,
              selected: p.directionUnclear ? const {} : {p.type},
              onSelectionChanged: (s) {
                if (s.isNotEmpty) actions.onType(s.first);
              },
            ),
            const SizedBox(height: BoLuiSpace.m),
            _FieldRow(
              key: const Key('card-shop'),
              label: l.fieldShop,
              value: shop.isEmpty ? l.unknownShop : shop,
              onTap: actions.onShop,
              strong: true,
            ),
            const SizedBox(height: BoLuiSpace.s),
            _CategoryRow(
              card: card,
              categories: categories,
              onPick: actions.onCategory,
              onMore: actions.onMoreCategories,
            ),
            const SizedBox(height: BoLuiSpace.s),
            SwitchListTile(
              key: const Key('card-own-transfer'),
              contentPadding: EdgeInsets.zero,
              title: Text(l.myOwnMoney),
              subtitle: Text(l.ownTransferHint, style: BoLuiType.caption),
              value: p.ownTransfer,
              onChanged: actions.onOwnTransfer,
            ),
            _FieldRow(
              key: const Key('card-note'),
              label: l.fieldNote,
              value: (p.note ?? '').isEmpty ? l.noteHint : p.note!,
              onTap: actions.onNote,
              muted: (p.note ?? '').isEmpty,
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldRow extends StatelessWidget {
  const _FieldRow({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.strong = false,
    this.muted = false,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final bool strong;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final c = BoLuiColors.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(BoLuiSpace.chipRadius),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: BoLuiSpace.s),
        child: Row(
          children: [
            SizedBox(
              width: 72,
              child: Text(
                label,
                style: BoLuiType.caption.copyWith(color: c.muted),
              ),
            ),
            Expanded(
              child: Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: (strong ? BoLuiType.title : BoLuiType.body).copyWith(
                  color: muted ? c.muted : c.ink,
                  fontSize: strong ? 18 : null,
                ),
              ),
            ),
            Icon(Icons.edit_outlined, size: 16, color: c.muted),
          ],
        ),
      ),
    );
  }
}

/// The picked category as a filled chip with its source caption, up to 3
/// option chips ("Suggested" for an AI chip) and More… (ui-direction.md, 5.2).
class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.card,
    required this.categories,
    required this.onPick,
    required this.onMore,
  });

  final CheckCardView card;
  final Map<String, Category> categories;
  final ValueChanged<String?> onPick;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final pickedId = card.pickedCategoryId;
    final picked = pickedId == null ? null : categories[pickedId];
    final source = card.payment.categoryId != null
        ? PickedSource.card
        : card.suggestion.pickedSource;
    final caption = switch (source) {
      PickedSource.card => l.youPicked,
      PickedSource.memory => l.youUsuallyPick,
      PickedSource.ai => l.aiSuggests,
      PickedSource.crowd => l.mostPeoplePick,
      PickedSource.none => null,
    };
    final chips = [
      for (final chip in card.suggestion.chips)
        if (chip.categoryId != pickedId && categories[chip.categoryId] != null)
          chip,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SizedBox(
              width: 72,
              child: Text(
                l.fieldCategory,
                style: BoLuiType.caption.copyWith(color: c.muted),
              ),
            ),
            Expanded(
              child: Wrap(
                spacing: BoLuiSpace.s,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  InputChip(
                    key: const Key('picked-category'),
                    avatar: CategoryDot(category: picked),
                    label: Text(picked?.name ?? l.uncategorized),
                    selected: picked != null,
                    showCheckmark: false,
                    onPressed: onMore,
                  ),
                  if (caption != null)
                    Text(
                      caption,
                      style: BoLuiType.caption.copyWith(color: c.muted),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: BoLuiSpace.xs),
        Padding(
          padding: const EdgeInsets.only(left: 72),
          child: Wrap(
            spacing: BoLuiSpace.s,
            runSpacing: BoLuiSpace.xs,
            children: [
              for (final chip in chips)
                ActionChip(
                  key: Key('chip-${chip.categoryId}'),
                  avatar: chip.source == ChipSource.ai
                      ? Icon(
                          Icons.auto_awesome_outlined,
                          size: 16,
                          color: c.primary,
                        )
                      : CategoryDot(category: categories[chip.categoryId]),
                  label: Text(
                    chip.source == ChipSource.ai
                        ? '${categories[chip.categoryId]!.name} · ${l.suggested}'
                        : categories[chip.categoryId]!.name,
                  ),
                  side: chip.source == ChipSource.ai
                      ? BorderSide(color: c.primary)
                      : null,
                  onPressed: () => onPick(chip.categoryId),
                ),
              ActionChip(
                key: const Key('chip-more'),
                label: Text(l.more),
                onPressed: onMore,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
