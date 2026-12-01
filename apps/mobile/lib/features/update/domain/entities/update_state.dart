import 'available_update.dart';

/// Why an update step failed. The screens show their own text per reason.
enum UpdateError {
  /// The manifest could not be read (manual check only).
  checkFailed,

  /// Android does not let BoLui install apps yet ("allow from this source").
  needsPermission,

  /// The download failed or ended early.
  downloadFailed,

  /// TC-UPD-01: the SHA-256 of the file is not the one of the manifest.
  checksumMismatch,

  /// TC-UPD-01: the APK is another app or another version (native ApkCheck).
  wrongApk,

  /// The Android installer failed.
  installFailed,
}

/// What the Check for updates screen and the Home banner show. Port of
/// Koban `UpdateState`.
sealed class UpdateState {
  const UpdateState();
}

final class UpdateIdle extends UpdateState {
  const UpdateIdle();

  @override
  bool operator ==(Object other) => other is UpdateIdle;

  @override
  int get hashCode => 1;
}

/// A manual check is running.
final class UpdateChecking extends UpdateState {
  const UpdateChecking();

  @override
  bool operator ==(Object other) => other is UpdateChecking;

  @override
  int get hashCode => 2;
}

final class UpdateUpToDate extends UpdateState {
  const UpdateUpToDate();

  @override
  bool operator ==(Object other) => other is UpdateUpToDate;

  @override
  int get hashCode => 3;
}

final class UpdateAvailable extends UpdateState {
  const UpdateAvailable(this.update);

  final AvailableUpdate update;

  @override
  bool operator ==(Object other) =>
      other is UpdateAvailable && other.update == update;

  @override
  int get hashCode => update.hashCode;

  @override
  String toString() => 'UpdateAvailable($update)';
}

/// [progress] is 0..1, or null while the size is unknown.
final class UpdateDownloading extends UpdateState {
  const UpdateDownloading(this.update, {this.progress});

  final AvailableUpdate update;
  final double? progress;

  @override
  bool operator ==(Object other) =>
      other is UpdateDownloading &&
      other.update == update &&
      other.progress == progress;

  @override
  int get hashCode => Object.hash(update, progress);

  @override
  String toString() => 'UpdateDownloading($progress)';
}

final class UpdateInstalling extends UpdateState {
  const UpdateInstalling(this.update);

  final AvailableUpdate update;

  @override
  bool operator ==(Object other) =>
      other is UpdateInstalling && other.update == update;

  @override
  int get hashCode => Object.hash(update, 5);
}

/// With [retry] set, "Later" goes back to [UpdateAvailable] for that update.
final class UpdateFailed extends UpdateState {
  const UpdateFailed(this.error, {this.retry});

  final UpdateError error;
  final AvailableUpdate? retry;

  @override
  bool operator ==(Object other) =>
      other is UpdateFailed && other.error == error && other.retry == retry;

  @override
  int get hashCode => Object.hash(error, retry);

  @override
  String toString() => 'UpdateFailed($error, retry: $retry)';
}
