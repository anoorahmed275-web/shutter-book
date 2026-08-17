/// Pure domain entity — no persistence annotations. Mirrors
/// `lib/models/user.dart` (the existing Hive model), minus Hive-specific
/// plumbing and plus the sync-relevant `ownerId`/timestamps that the SQLite
/// schema requires but the domain layer still needs to reason about.
class User {
  final String id;
  final String? ownerId;
  final String name;
  final String email;
  final String phone;

  /// SHA-256 hash of the password. Hashing itself is not this layer's
  /// concern — see the Phase 2A summary for why.
  final String passwordHash;
  final DateTime createdAt;
  final DateTime updatedAt;

  const User({
    required this.id,
    this.ownerId,
    required this.name,
    required this.email,
    required this.phone,
    required this.passwordHash,
    required this.createdAt,
    required this.updatedAt,
  });

  User copyWith({
    String? name,
    String? email,
    String? phone,
    String? passwordHash,
    DateTime? updatedAt,
  }) {
    return User(
      id: id,
      ownerId: ownerId,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      passwordHash: passwordHash ?? this.passwordHash,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
