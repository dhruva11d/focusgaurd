/// Chosen by the user at registration and fixed from then on. Only a
/// [host] can create a Community room; a [general] user can join rooms
/// and sessions they've been given access to.
enum AccountRole { host, general }

class Account {
  const Account({
    required this.id,
    required this.displayName,
    required this.role,
  });

  final String id;
  final String displayName;
  final AccountRole role;
}
