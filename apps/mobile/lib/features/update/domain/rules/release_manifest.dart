import 'dart:convert';

import '../entities/available_update.dart';

/// Reads the releases manifest `latest.json` (TR-UPD-01):
/// `{versionCode, versionName, apkUrl, sha256, notes}`. Port of Koban
/// `ReleaseParser`, with the S3 manifest instead of the GitHub release.
abstract final class ReleaseManifest {
  static final _sha256 = RegExp(r'^[0-9a-fA-F]{64}$');

  /// The longest notes text the app shows.
  static const maxNotes = 500;

  /// The update when the manifest offers a version code higher than
  /// [installedVersionCode]. Null when nothing is newer or the JSON is bad
  /// (no number, no valid SHA-256, no http(s) APK link).
  static AvailableUpdate? parse(String json, int installedVersionCode) {
    try {
      final root = jsonDecode(json);
      if (root is! Map) return null;
      final code = root['versionCode'];
      final versionCode = code is int
          ? code
          : code is String
          ? int.tryParse(code)
          : null;
      if (versionCode == null || versionCode <= 0 || versionCode > 0x7fffffff) {
        return null;
      }
      if (versionCode <= installedVersionCode) return null;
      final sha = root['sha256'];
      if (sha is! String || !_sha256.hasMatch(sha.trim())) return null;
      final url = root['apkUrl'];
      final uri = url is String ? Uri.tryParse(url.trim()) : null;
      if (uri == null ||
          !(uri.isScheme('https') || uri.isScheme('http')) ||
          uri.host.isEmpty) {
        return null;
      }
      final name = root['versionName'];
      final notes = root['notes'] is String ? root['notes'] as String : '';
      return AvailableUpdate(
        versionCode: versionCode,
        versionName: name is String && name.trim().isNotEmpty
            ? name.trim()
            : '$versionCode',
        apkUrl: uri.toString(),
        sha256: sha.trim().toLowerCase(),
        notes: notes.length > maxNotes ? notes.substring(0, maxNotes) : notes,
      );
    } catch (_) {
      return null;
    }
  }
}
