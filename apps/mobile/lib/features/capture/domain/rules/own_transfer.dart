import 'top_up.dart';

/// BR-OWN-01: a payment is an own transfer when its text is a wallet reload or
/// top-up, or its counterparty key is in the user's My accounts list.
bool isOwnTransfer({
  required String text,
  required String counterpartyKey,
  required Set<String> myAccountKeys,
}) =>
    looksLikeTopUp(text) ||
    (counterpartyKey.isNotEmpty && myAccountKeys.contains(counterpartyKey));
