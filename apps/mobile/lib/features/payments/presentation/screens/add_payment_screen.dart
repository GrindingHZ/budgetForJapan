import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/di/repositories.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/amount_input.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../core/utils/periods.dart';
import '../../../../core/widgets/category_widgets.dart';
import '../../../../core/widgets/input_sheets.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../categories/domain/entities/category.dart';
import '../../domain/entities/payment.dart';
import '../../domain/entities/payment_type.dart';

/// Add payment (BR-CHK-08): a cash payment typed by hand with a number pad:
/// amount, type, counterparty, category, date and note. Saved with source manual.
class AddPaymentScreen extends ConsumerStatefulWidget {
  const AddPaymentScreen({super.key});

  @override
  ConsumerState<AddPaymentScreen> createState() => _AddPaymentScreenState();
}

class _AddPaymentScreenState extends ConsumerState<AddPaymentScreen> {
  String _amount = '';
  PaymentType _type = PaymentType.spent;
  String _shop = '';
  String? _categoryId;
  String _note = '';
  int? _paidAt;
  bool _saving = false;
  bool _discarded = false;

  static final _time = DateFormat('HH:mm', 'en_US');

  bool get _dirty =>
      _amount.isNotEmpty ||
      _shop.isNotEmpty ||
      _note.isNotEmpty ||
      _categoryId != null;

  Future<void> _confirmDiscard() async {
    final l = context.l10n;
    final discard = await showAppBottomSheet<bool>(
      context: context,
      title: l.addPaymentDiscardTitle,
      builder: (sheet) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.addPaymentDiscardBody,
              style: AppText.body.copyWith(color: sheet.colors.fgMuted),
            ),
            const SizedBox(height: AppSpace.s24),
            SecondaryButton(
              key: const Key('add-discard-confirm'),
              label: l.addPaymentDiscard,
              destructive: true,
              onPressed: () => Navigator.pop(sheet, true),
            ),
            const SizedBox(height: AppSpace.s4),
            TertiaryButton(
              key: const Key('add-discard-keep'),
              label: l.addPaymentKeepEditing,
              expand: true,
              onPressed: () => Navigator.pop(sheet, false),
            ),
          ],
        ),
      ),
    );
    if (discard == true && mounted) {
      setState(() => _discarded = true);
      // PopScope reads canPop from the next build.
      await WidgetsBinding.instance.endOfFrame;
      if (mounted) await Navigator.of(context).maybePop();
    }
  }

  Future<void> _save() async {
    final amount = AmountInput.toAmount(_amount);
    if (amount == null || _saving) return;
    setState(() => _saving = true);
    await ref
        .read(paymentRepositoryProvider)
        .addManual(
          ManualPaymentInput(
            amount: amount,
            type: _type,
            counterpartyName: _shop,
            categoryId: _categoryId,
            paidAt:
                _paidAt ?? ref.read(clockProvider).now().millisecondsSinceEpoch,
            note: _note,
          ),
        );
    if (!mounted) return;
    showToast(
      context,
      context.l10n.paymentAdded,
      icon: PhosphorIconsFill.checkCircle,
    );
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) await Navigator.of(context).maybePop();
  }

  Future<void> _pickCategory() async {
    final all = ref.read(categoriesProvider).value ?? const <Category>[];
    final used = await ref
        .read(paymentRepositoryProvider)
        .watchMostUsedCategoryIds(_type, 3)
        .first;
    if (!mounted) return;
    final picked = await CategorySheet.show(
      context,
      categories: [
        for (final c in all)
          if (c.type == _type && !c.archived) c,
      ],
      mostUsedIds: used,
      selectedId: _categoryId,
    );
    if (picked != null) {
      setState(
        () => _categoryId = picked == CategorySheet.none ? null : picked,
      );
    }
  }

  Future<void> _pickDate(int paidAt) async {
    final ms = await InputSheets.dateTime(context, initialMs: paidAt);
    if (ms != null) setState(() => _paidAt = ms);
  }

  Future<void> _editShop() async {
    final l = context.l10n;
    final v = await InputSheets.text(
      context,
      title: l.fieldShop,
      initial: _shop,
      hint: l.shopHint,
    );
    if (v != null) setState(() => _shop = v);
  }

  Future<void> _editNote() async {
    final v = await InputSheets.text(
      context,
      title: context.l10n.fieldNote,
      initial: _note,
      maxLength: 280,
    );
    if (v != null) setState(() => _note = v);
  }

  /// "Today, 12:40" or "28 Nov, 09:15".
  String _dateLabel(int ms, DateTime now) {
    final t = Myt.wallOfMs(ms);
    final n = Myt.wall(now);
    final today = t.year == n.year && t.month == n.month && t.day == n.day;
    return today
        ? context.l10n.addPaymentToday(_time.format(t))
        : DateLabels.dayTime(ms, now: now);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final categories = ref.watch(categoryMapProvider);
    final category = categories[_categoryId];
    final now = ref.watch(clockProvider).now();
    final paidAt = _paidAt ?? now.millisecondsSinceEpoch;
    final amount = AmountInput.toAmount(_amount);
    return PopScope(
      canPop: !_dirty || _saving || _discarded,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard();
      },
      child: Scaffold(
        // The keypad is the input: a sheet's keyboard must not squash the page.
        resizeToAvoidBottomInset: false,
        appBar: AppTopBar(
          action: TopBarPill(
            key: const Key('add-datetime'),
            icon: PhosphorIconsRegular.calendarBlank,
            label: _dateLabel(paidAt, now),
            dropdown: true,
            onTap: () => _pickDate(paidAt),
          ),
        ),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(top: AppSpace.s8),
                  children: [
                    Center(
                      child: SegmentedTabs<PaymentType>(
                        key: const Key('add-type'),
                        segments: {
                          PaymentType.spent: l.spent,
                          PaymentType.received: l.received,
                        },
                        selected: _type,
                        onChanged: (t) => setState(() {
                          if (_type != t) _categoryId = null;
                          _type = t;
                        }),
                      ),
                    ),
                    const SizedBox(height: AppSpace.s24),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.s32,
                      ),
                      child: SizedBox(
                        height: 88,
                        child: Center(
                          child: BigAmount(
                            key: const Key('add-amount'),
                            amount: _amount,
                            currency: 'RM',
                            showCursor: true,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpace.s4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          PhosphorIconsRegular.pencilSimpleLine,
                          size: AppSize.iconS,
                          color: c.fgMuted,
                        ),
                        const SizedBox(width: AppSpace.s6),
                        Text(
                          l.addPaymentByHand,
                          style: AppText.label2.copyWith(color: c.fgMuted),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.s16),
                    ListCell.navigation(
                      key: const Key('add-shop'),
                      media: const IconCircle(PhosphorIconsRegular.storefront),
                      title: _shop.isEmpty ? l.shopHint : _shop,
                      description: l.fieldShop,
                      onTap: _editShop,
                    ),
                    ListCell.navigation(
                      key: const Key('add-category'),
                      media: CategoryIcon(category: category),
                      title: category?.name ?? l.uncategorized,
                      description: l.fieldCategory,
                      onTap: _pickCategory,
                    ),
                    ListCell.navigation(
                      key: const Key('add-note'),
                      media: const IconCircle(PhosphorIconsRegular.notePencil),
                      title: _note.isEmpty ? l.noteHint : _note,
                      description: l.fieldNote,
                      onTap: _editNote,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.gutter,
                  AppSpace.s8,
                  AppSpace.gutter,
                  AppSpace.s4,
                ),
                child: PrimaryButton(
                  key: const Key('add-save'),
                  label: l.savePayment,
                  loading: _saving,
                  onPressed: amount == null || _saving ? null : _save,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12),
                child: NumberPad(
                  keyHeight: 60,
                  onKey: (k) =>
                      setState(() => _amount = AmountInput.press(_amount, k)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
