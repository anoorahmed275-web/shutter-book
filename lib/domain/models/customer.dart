/// Pure domain entity — no persistence annotations. Mirrors
/// `lib/models/customer.dart`.
class Customer {
  final String id;
  final String? ownerId;
  final String name;
  final String phone;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Customer({
    required this.id,
    this.ownerId,
    required this.name,
    required this.phone,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  Customer copyWith({
    String? name,
    String? phone,
    String? notes,
    DateTime? updatedAt,
  }) {
    return Customer(
      id: id,
      ownerId: ownerId,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      notes: notes ?? this.notes,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
