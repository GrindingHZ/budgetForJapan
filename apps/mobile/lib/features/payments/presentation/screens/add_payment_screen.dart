import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/di/repositories.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/amount_input.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../core/widgets/category_widgets.dart';
import '../../../../core/widgets/input_sheets.dart';
import '../../../categories/domain/entities/category.dart';
import '../../domain/entities/payment.dart';
import '../../domain/entities/payment_type.dart';
import '../widgets/number_pad.dart';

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
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.l10n.paymentAdded)));
    await Navigator.of(context).maybePop();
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

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final categories = ref.watch(categoryMapProvider);
    final now = ref.watch(clockProvider).now();
    final paidAt = _paidAt ?? now.millisecondsSinceEpoch;
    final amount = AmountInput.toAmount(_amount);
    return Scaffold(
      appBar: AppBar(title: Text(l.addPaymentTitle)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(BoLuiSpace.m),
                children: [
                  Center(
                    child: Text(
                      '${_type == PaymentType.received ? '+ ' : ''}RM ${_amount.isEmpty ? '0' : _amount}',
                      key: const Key('add-amount'),
                      style: BoLuiType.display.copyWith(
                        color: _type == PaymentType.received
                            ? c.received
                            : c.ink,
                      ),
                    ),
                  ),
                  const SizedBox(height: BoLuiSpace.m),
                  Center(
                    child: SegmentedButton<PaymentType>(
                      key: const Key('add-type'),
                      segments: [
                        ButtonSegment(
                          value: PaymentType.spent,
                          label: Text(l.spent),
                        ),
                        ButtonSegment(
                          value: PaymentType.received,
                          label: Text(l.received),
                        ),
                      ],
                      selected: {_type},
                      onSelectionChanged: (s) => setState(() {
                        if (_type != s.first) _categoryId = null;
                        _type = s.first;
                      }),
                    ),
                  ),
                  const SizedBox(height: BoLuiSpace.m),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          key: const Key('add-shop'),
                          leading: const Icon(Icons.storefront_outlined),
                          title: Text(_shop.isEmpty ? l.shopHint : _shop),
                          onTap: () async {
                            final v = await InputSheets.text(
                              context,
                              title: l.fieldShop,
                              initial: _shop,
                              hint: l.shopHint,
                            );
                            if (v != null) setState(() => _shop = v);
                          },
                        ),
                        ListTile(
                          key: const Key('add-category'),
                          leading: CategoryDot(
                            category: categories[_categoryId],
                            size: 14,
                          ),
                          title: Text(
                            categories[_categoryId]?.name ?? l.uncategorized,
                          ),
                          onTap: _pickCategory,
                        ),
                        ListTile(
                          key: const Key('add-datetime'),
                          leading: const Icon(Icons.schedule),
                          title: Text(DateLabels.dayTime(paidAt, now: now)),
                          onTap: () async {
                            final ms = await InputSheets.dateTime(
                              context,
                              initialMs: paidAt,
                            );
                            if (ms != null) setState(() => _paidAt = ms);
                          },
                        ),
                        ListTile(
                          key: const Key('add-note'),
                          leading: const Icon(Icons.notes),
                          title: Text(_note.isEmpty ? l.noteHint : _note),
                          onTap: () async {
                            final v = await InputSheets.text(
                              context,
                              title: l.fieldNote,
                              initial: _note,
                              maxLength: 280,
                            );
                            if (v != null) setState(() => _note = v);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            NumberPad(
              onKey: (k) =>
                  setState(() => _amount = AmountInput.press(_amount, k)),
            ),
            Padding(
              padding: const EdgeInsets.all(BoLuiSpace.m),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('add-save'),
                  onPressed: amount == null || _saving ? null : _save,
                  child: Text(l.savePayment),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
