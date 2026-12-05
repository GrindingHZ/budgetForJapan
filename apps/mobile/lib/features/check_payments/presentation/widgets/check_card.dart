import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/category_widgets.dart';
import '../../../../core/widgets/hero_amount.dart';
import '../../../../core/widgets/ui/ui.dart';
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

/// One waiting payment (BR-CHK-01): source app and time, the amount, shop,
/// AI hints, Spent/Received, the category with suggestion chips, own transfer
/// and note.
class CheckCard extends StatelessWidget {
  const CheckCard({
    super.key,
    required this.card,
    required this.categories,
    required this.now,
    required this.actions,
  });

  final CheckCardView card;
  final Map<String, Category> categories;
  final DateTime now;
  final CheckCardActions actions;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final p = card.payment;
    final received = p.type == PaymentType.received && !p.directionUnclear;
    final shop = p.merchant?.trim() ?? '';
    final aiAmount = rules.aiAmountHint(p);
    final hints = [
      if (p.directionUnclear)
        StatusPill(
          key: const Key('direction-unclear'),
          label: l.directionUnclear,
          tone: StatusTone.warning,
          icon: PhosphorIconsBold.arrowsDownUp,
        ),
      if (aiAmount != null)
        StatusPill(
          key: const Key('ai-amount-hint'),
          label: l.aiReadAmount(Money.rm(aiAmount)),
          tone: StatusTone.warning,
          icon: PhosphorIconsFill.sparkle,
        ),
      if (rules.isUnchecked(p))
        StatusPill(
          key: const Key('unchecked'),
          label: l.unchecked,
          icon: PhosphorIconsBold.question,
        ),
      if (rules.mightNotBePayment(p))
        StatusPill(
          key: const Key('ai-not-payment-hint'),
          label: l.aiMightNotBePayment,
          tone: StatusTone.warning,
          icon: PhosphorIconsFill.sparkle,
        ),
      if (p.ownTransfer)
        StatusPill(
          label: l.ownTransfer,
          icon: PhosphorIconsBold.arrowsLeftRight,
        ),
    ];
    const gutter = EdgeInsets.symmetric(horizontal: AppSpace.gutter);
    return Material(
      color: c.bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.cardLarge),
        side: BorderSide(color: c.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(top: AppSpace.s12, bottom: AppSpace.s8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: gutter,
              child: Row(
                children: [
                  Icon(
                    PhosphorIconsRegular.bellSimple,
                    size: AppSize.iconS,
                    color: c.fgMuted,
                  ),
                  const SizedBox(width: AppSpace.s6),
                  Expanded(
                    child: Text(
                      l.fromApp(card.appName),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.label1.copyWith(color: c.fgMuted),
                    ),
                  ),
                  const SizedBox(width: AppSpace.s8),
                  _Editable(
                    key: const Key('card-datetime'),
                    onTap: actions.onDateTime,
                    child: Text(
                      DateLabels.dayTime(p.postTime, now: now),
                      style: AppText.money(
                        AppText.label2,
                      ).copyWith(color: c.fgMuted),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.s12),
            Padding(
              padding: gutter,
              child: Align(
                alignment: Alignment.centerLeft,
                child: _Editable(
                  key: const Key('card-amount'),
                  onTap: actions.onAmount,
                  child: HeroAmount(amount: p.amount, received: received),
                ),
              ),
            ),
            Padding(
              padding: gutter,
              child: Align(
                alignment: Alignment.centerLeft,
                child: _Editable(
                  key: const Key('card-shop'),
                  onTap: actions.onShop,
                  child: Text(
                    shop.isEmpty ? l.unknownShop : shop,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.title3.copyWith(
                      color: shop.isEmpty ? c.fgMuted : c.fg,
                    ),
                  ),
                ),
              ),
            ),
            if (hints.isNotEmpty) ...[
              const SizedBox(height: AppSpace.s8),
              Padding(
                padding: gutter,
                child: Wrap(
                  spacing: AppSpace.s8,
                  runSpacing: AppSpace.s8,
                  children: hints,
                ),
              ),
            ],
            const SizedBox(height: AppSpace.s16),
            Divider(height: 1, thickness: 1, color: c.line),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter,
                AppSpace.s12,
                AppSpace.gutter - AppSpace.s4,
                AppSpace.s4,
              ),
              child: Row(
                children: [
                  Text(
                    l.fieldType,
                    style: AppText.body.copyWith(color: c.fgMuted),
                  ),
                  const Spacer(),
                  SegmentedTabs<PaymentType?>(
                    key: const Key('card-type'),
                    segments: {
                      PaymentType.spent: l.spent,
                      PaymentType.received: l.received,
                    },
                    selected: p.directionUnclear ? null : p.type,
                    onChanged: (t) => actions.onType(t!),
                  ),
                ],
              ),
            ),
            _CategoryRow(
              card: card,
              categories: categories,
              onPick: actions.onCategory,
              onMore: actions.onMoreCategories,
            ),
            ListCell.toggle(
              key: const Key('card-own-transfer'),
              media: const IconCircle(PhosphorIconsRegular.arrowsLeftRight),
              title: l.ownTransfer,
              description: l.ownTransferSwitchHint,
              value: p.ownTransfer,
              onChanged: actions.onOwnTransfer,
            ),
            ListCell.navigation(
              key: const Key('card-note'),
              media: const IconCircle(PhosphorIconsRegular.notePencil),
              title: (p.note ?? '').isEmpty ? l.noteHint : p.note!,
              description: (p.note ?? '').isEmpty ? null : l.fieldNote,
              onTap: actions.onNote,
            ),
          ],
        ),
      ),
    );
  }
}

/// A value that opens its edit sheet: a quiet pencil after it.
class _Editable extends StatelessWidget {
  const _Editable({super.key, required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(AppRadius.r8),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSpace.s32),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: child),
          const SizedBox(width: AppSpace.s6),
          Icon(
            PhosphorIconsRegular.pencilSimple,
            size: AppSize.iconS,
            color: context.colors.fgMuted,
          ),
        ],
      ),
    ),
  );
}

/// The picked category as a row with its source caption ("Suggested by AI"),
/// then up to 3 suggestion chips and More… (ui-direction.md, 5.2).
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
    final c = context.colors;
    final pickedId = card.pickedCategoryId;
    final picked = pickedId == null ? null : categories[pickedId];
    final source = card.payment.categoryId != null
        ? PickedSource.card
        : card.suggestion.pickedSource;
    final caption = switch (source) {
      PickedSource.card => l.youPicked,
      PickedSource.memory => l.youUsuallyPick,
      PickedSource.crowd => l.mostPeoplePick,
      PickedSource.ai || PickedSource.none => null,
    };
    final chips = [
      for (final chip in card.suggestion.chips)
        if (chip.categoryId != pickedId && categories[chip.categoryId] != null)
          chip,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ListCell(
          key: const Key('picked-category'),
          media: CategoryIcon(category: picked),
          title: picked?.name ?? l.uncategorized,
          description: caption,
          end: source == PickedSource.ai
              ? StatusPill(
                  label: l.aiSuggests,
                  tone: StatusTone.primary,
                  icon: PhosphorIconsFill.sparkle,
                )
              : null,
          chevron: true,
          onTap: onMore,
        ),
        if (chips.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter + AppSize.media + AppSpace.s12,
              0,
              AppSpace.gutter,
              AppSpace.s8,
            ),
            child: Wrap(
              spacing: AppSpace.s8,
              runSpacing: AppSpace.s8,
              children: [
                for (final chip in chips)
                  _Chip(
                    key: Key('chip-${chip.categoryId}'),
                    label: chip.source == ChipSource.ai
                        ? '${categories[chip.categoryId]!.name} · ${l.suggested}'
                        : categories[chip.categoryId]!.name,
                    leading: chip.source == ChipSource.ai
                        ? Icon(
                            PhosphorIconsFill.sparkle,
                            size: AppSize.iconS,
                            color: c.fgPrimary,
                          )
                        : CategoryDot(category: categories[chip.categoryId]),
                    primary: chip.source == ChipSource.ai,
                    onTap: () => onPick(chip.categoryId),
                  ),
                _Chip(
                  key: const Key('chip-more'),
                  label: l.more,
                  onTap: onMore,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// A compact pill choice: grey, or primary wash for the AI suggestion.
class _Chip extends StatelessWidget {
  const _Chip({
    super.key,
    required this.label,
    required this.onTap,
    this.leading,
    this.primary = false,
  });

  final String label;
  final VoidCallback onTap;
  final Widget? leading;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: primary ? c.bgPrimaryWash : c.bgSecondary,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSize.controlCompact),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leading != null) ...[
                  leading!,
                  const SizedBox(width: AppSpace.s6),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.label1.copyWith(
                      color: primary ? c.fgPrimary : c.fg,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
