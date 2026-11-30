/// TR-ARC-05: time comes from a Clock so tests control it.
abstract interface class Clock {
  /// The current instant (UTC).
  DateTime now();
}

/// The phone clock.
class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now().toUtc();
}

/// A clock that stays at [current] until a test moves it.
class FixedClock implements Clock {
  FixedClock(DateTime current) : _current = current.toUtc();

  DateTime _current;

  @override
  DateTime now() => _current;

  void set(DateTime t) => _current = t.toUtc();

  void advance(Duration d) => _current = _current.add(d);
}

extension ClockMs on Clock {
  /// Milliseconds since 1970 UTC, the database time format (12.4).
  int nowMs() => now().millisecondsSinceEpoch;
}
