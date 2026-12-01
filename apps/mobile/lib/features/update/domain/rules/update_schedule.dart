/// When the app reads the releases manifest (TR-UPD-01: once a day). Port of
/// Koban `UpdateSchedule`.
abstract final class UpdateSchedule {
  static const checkIntervalMs = 86400000;

  /// Never checks without a manifest URL ([enabled]). A manual check runs at
  /// once. An automatic check runs after one day, or when the clock went back.
  static bool shouldCheck({
    required bool enabled,
    required int lastCheckMs,
    required int nowMs,
    required bool manual,
  }) =>
      enabled &&
      (manual || nowMs < lastCheckMs || nowMs - lastCheckMs >= checkIntervalMs);
}
