import '../../domain/entities/me.dart';
import '../../domain/repositories/account_repository.dart';
import '../datasources/remote/account_remote.dart';
import '../models/me_dto.dart';

class AccountRepositoryImpl implements AccountRepository {
  AccountRepositoryImpl(this._remote);

  final AccountRemote _remote;

  @override
  Future<Me> me() => _remote.me();

  @override
  Future<Me> update({
    String? username,
    String? displayName,
    String? consentVersion,
  }) => _remote.update(
    UpdateMeDto(
      username: username,
      displayName: displayName?.trim(),
      consentVersion: consentVersion,
    ),
  );

  @override
  Future<UsernameAvailability> usernameAvailable(String username) =>
      _remote.usernameAvailable(username);

  @override
  Future<void> deleteAccount() => _remote.deleteMe();
}
