import '../../domain/repositories/ai_reading_repositories.dart';
import '../../domain/repositories/my_accounts_repository.dart';

/// My accounts labels plus the signed-in profile's name (BR-AIX-02).
class MyAccountsAndProfileNames implements OwnNamesSource {
  MyAccountsAndProfileNames({
    required MyAccountsRepository myAccounts,
    required Future<String?> Function() profileName,
  }) : _myAccounts = myAccounts,
       _profileName = profileName;

  final MyAccountsRepository _myAccounts;
  final Future<String?> Function() _profileName;

  @override
  Future<List<String>> names() async {
    final accounts = await _myAccounts.watchAll().first;
    String? profile;
    try {
      profile = await _profileName();
    } catch (_) {}
    return [
      for (final a in accounts) a.label,
      if (profile != null && profile.trim().isNotEmpty) profile,
    ];
  }
}
