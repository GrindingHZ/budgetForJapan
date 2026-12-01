import '../../domain/repositories/suggestion_repositories.dart';

/// [LookupGate] from two checks: signed in (BR-ACC-01) and online. A check
/// that throws counts as no.
class CallbackLookupGate implements LookupGate {
  const CallbackLookupGate({required this.signedIn, required this.online});

  final Future<bool> Function() signedIn;
  final Future<bool> Function() online;

  @override
  Future<bool> allowed() async {
    try {
      return await signedIn() && await online();
    } catch (_) {
      return false;
    }
  }
}
