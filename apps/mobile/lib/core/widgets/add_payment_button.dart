import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../l10n/l10n.dart';
import '../router/push_once.dart';
import '../router/routes.dart';
import '../theme/tokens.dart';
import 'ui/ui.dart';

/// The + that opens Add payment, top right on Home and Activity. Both put it
/// in a row [TopSearchBar.height] tall, [endInset] from the screen edge, so it
/// stays in one spot between the tabs.
class AddPaymentButton extends StatelessWidget {
  const AddPaymentButton({super.key});

  /// From the screen edge to the button's tap target.
  static const endInset = AppSpace.gutter;

  @override
  Widget build(BuildContext context) => CircleIconButton(
    icon: PhosphorIconsBold.plus,
    tooltip: context.l10n.addPayment,
    onPressed: () => context.pushOnce(Routes.addPayment),
  );
}
