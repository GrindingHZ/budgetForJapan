import 'package:uuid/uuid.dart';

/// TR-ARC-05: ids come from an IdGenerator so tests control them.
abstract interface class IdGenerator {
  String newId();
}

/// UUID version 7 (time ordered), the id format of every synced record (12.4).
class UuidV7Generator implements IdGenerator {
  const UuidV7Generator();

  static const _uuid = Uuid();

  @override
  String newId() => _uuid.v7();
}

/// Ids "id-1", "id-2", … for tests.
class SequentialIdGenerator implements IdGenerator {
  SequentialIdGenerator([this.prefix = 'id-']);

  final String prefix;
  var _n = 0;

  @override
  String newId() => '$prefix${++_n}';
}
