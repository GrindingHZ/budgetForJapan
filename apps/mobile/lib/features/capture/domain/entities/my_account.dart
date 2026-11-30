/// One name the user's own transfers show (BR-OWN-02).
class MyAccount {
  const MyAccount({
    required this.id,
    required this.counterpartyKey,
    required this.label,
  });

  final String id;
  final String counterpartyKey;
  final String label;
}
