/// An APK newer than the installed app, from the releases manifest
/// `android/latest.json` (TR-UPD-01, spec 15.6).
class AvailableUpdate {
  const AvailableUpdate({
    required this.versionCode,
    required this.versionName,
    required this.apkUrl,
    required this.sha256,
    required this.notes,
  });

  final int versionCode;
  final String versionName;
  final String apkUrl;

  /// Lower-case hex SHA-256 of the APK (64 characters).
  final String sha256;
  final String notes;

  @override
  bool operator ==(Object other) =>
      other is AvailableUpdate &&
      other.versionCode == versionCode &&
      other.versionName == versionName &&
      other.apkUrl == apkUrl &&
      other.sha256 == sha256 &&
      other.notes == notes;

  @override
  int get hashCode =>
      Object.hash(versionCode, versionName, apkUrl, sha256, notes);

  @override
  String toString() => 'AvailableUpdate($versionCode, $versionName)';
}
