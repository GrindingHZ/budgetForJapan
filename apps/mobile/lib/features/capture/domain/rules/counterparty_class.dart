/// BR-KEY-02: business, person or unknown. Decides what may leave the phone.
enum CounterpartyClass {
  business,
  person,
  unknown;

  /// The wire and database name.
  String get wireName => name;

  static CounterpartyClass fromWire(String value) => values.firstWhere(
    (e) => e.name == value,
    orElse: () => throw ArgumentError('Unknown CounterpartyClass: $value'),
  );
}
