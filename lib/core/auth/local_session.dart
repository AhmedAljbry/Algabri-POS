enum UserRole { owner, cashier }

class LocalIdentity {
  const LocalIdentity(this.id, this.name, this.role, this.expiresAt);

  final String id;
  final String name;
  final UserRole role;
  final DateTime expiresAt;

  bool get isOwner => role == UserRole.owner;
}

class LocalSession {
  LocalSession({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  static const lifetime = Duration(hours: 8);
  final DateTime Function() _clock;
  LocalIdentity? _identity;

  LocalIdentity start(String id, String name, UserRole role) {
    return _identity = LocalIdentity(id, name, role, _clock().add(lifetime));
  }

  void end() => _identity = null;

  LocalIdentity requireUser() {
    final identity = _identity;
    if (identity == null || !_clock().isBefore(identity.expiresAt)) {
      throw StateError('Sign in to continue.');
    }
    return identity;
  }

  LocalIdentity requireOwner() {
    final identity = requireUser();
    if (!identity.isOwner) throw StateError('Owner access is required.');
    return identity;
  }
}
