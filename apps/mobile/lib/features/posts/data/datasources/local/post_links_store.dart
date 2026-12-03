import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../domain/repositories/posts_repository.dart';

/// BR-PST-05: paymentId → post ids made on this phone, as one JSON map in
/// shared_preferences. A settings-sized map (a few posts per payment at most),
/// so no drift table or schema migration is needed. It is a convenience: the
/// feed also tells my own posts' paymentId.
class PrefsPostLinks implements PostLinksRepository {
  PrefsPostLinks(this._prefs);

  final SharedPreferencesAsync _prefs;

  static const key = 'posts.byPayment';

  Future<Map<String, List<String>>> _read() async {
    final raw = await _prefs.getString(key);
    if (raw == null || raw.isEmpty) return {};
    try {
      final m = jsonDecode(raw) as Map<String, Object?>;
      return {
        for (final e in m.entries)
          e.key: [for (final v in (e.value as List?) ?? const []) '$v'],
      };
    } catch (_) {
      return {};
    }
  }

  Future<void> _write(Map<String, List<String>> m) async {
    m.removeWhere((_, v) => v.isEmpty);
    await _prefs.setString(key, jsonEncode(m));
  }

  @override
  Future<List<String>> postIdsOf(String paymentId) async =>
      (await _read())[paymentId] ?? const [];

  @override
  Future<void> add(String paymentId, String postId) async {
    final m = await _read();
    final list = m.putIfAbsent(paymentId, () => []);
    if (!list.contains(postId)) list.add(postId);
    await _write(m);
  }

  @override
  Future<void> removePost(String postId) async {
    final m = await _read();
    for (final v in m.values) {
      v.remove(postId);
    }
    await _write(m);
  }

  @override
  Future<void> clear() => _prefs.remove(key);

  @override
  Future<void> removePayment(String paymentId) async {
    final m = await _read();
    m.remove(paymentId);
    await _write(m);
  }
}
