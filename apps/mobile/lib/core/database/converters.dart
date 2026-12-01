import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';

import '../utils/money.dart';

/// Stores money as text with 2 decimals, for example "12.50" (Koban MoneyConverter).
class MoneyConverter extends TypeConverter<Decimal, String> {
  const MoneyConverter();

  @override
  Decimal fromSql(String fromDb) => Money.fromText(fromDb);

  @override
  String toSql(Decimal value) => Money.plain(value);
}
