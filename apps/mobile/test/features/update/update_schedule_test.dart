import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/update/domain/rules/update_schedule.dart';

/// TR-UPD-01: once a day (port of Koban update_schedule_test).
void main() {
  test('without a manifest URL it never checks', () {
    expect(
      UpdateSchedule.shouldCheck(
        enabled: false,
        lastCheckMs: 0,
        nowMs: 100000000,
        manual: true,
      ),
      false,
    );
  });

  test('a manual check runs at once', () {
    expect(
      UpdateSchedule.shouldCheck(
        enabled: true,
        lastCheckMs: 99999999,
        nowMs: 100000000,
        manual: true,
      ),
      true,
    );
  });

  test('TR-UPD-01 an automatic check waits one day', () {
    expect(
      UpdateSchedule.shouldCheck(
        enabled: true,
        lastCheckMs: 100000000,
        nowMs: 100000000 + 86399999,
        manual: false,
      ),
      false,
    );
  });

  test('TR-UPD-01 an automatic check runs after one day', () {
    expect(
      UpdateSchedule.shouldCheck(
        enabled: true,
        lastCheckMs: 100000000,
        nowMs: 100000000 + 86400000,
        manual: false,
      ),
      true,
    );
  });

  test('a clock set back checks', () {
    expect(
      UpdateSchedule.shouldCheck(
        enabled: true,
        lastCheckMs: 200000000,
        nowMs: 100000000,
        manual: false,
      ),
      true,
    );
  });
}
