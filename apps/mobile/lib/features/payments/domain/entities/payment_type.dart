/// Spent (money out) or Received (money in) (glossary 1.5).
enum PaymentType {
  spent,
  received;

  String get wireName => name;

  bool get isReceived => this == PaymentType.received;

  static PaymentType fromWire(String value) => values.firstWhere(
    (e) => e.name == value,
    orElse: () => throw ArgumentError('Unknown PaymentType: $value'),
  );
}

/// Where a saved payment came from.
enum PaymentSource {
  notification,
  manual;

  String get wireName => name;

  static PaymentSource fromWire(String value) => values.firstWhere(
    (e) => e.name == value,
    orElse: () => throw ArgumentError('Unknown PaymentSource: $value'),
  );
}
