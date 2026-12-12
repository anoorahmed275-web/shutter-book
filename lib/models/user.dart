import 'package:hive/hive.dart';

part 'user.g.dart';

@HiveType(typeId: 0)
class User extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  String email;

  @HiveField(3)
  String phone;

  @HiveField(4)
  String passwordHash;

  // --- Business / studio profile (added in the purple update; all nullable so
  // existing stored users load unchanged). ---
  @HiveField(5)
  String? businessName;

  @HiveField(6)
  String? address;

  /// Local file path to the studio logo image (optional).
  @HiveField(7)
  String? logoPath;

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.passwordHash,
    this.businessName,
    this.address,
    this.logoPath,
  });

  /// Display name for the header — prefers the business name, falls back to the
  /// personal name.
  String get displayBusinessName =>
      (businessName != null && businessName!.trim().isNotEmpty)
          ? businessName!.trim()
          : name;

  /// Builds a User from a backup file entry.
  factory User.fromJson(Map<String, dynamic> json) => User(
        id: json['id'] as String,
        name: (json['name'] as String?) ?? '',
        email: (json['email'] as String?) ?? '',
        phone: (json['phone'] as String?) ?? '',
        passwordHash: (json['passwordHash'] as String?) ?? '',
        businessName: json['businessName'] as String?,
        address: json['address'] as String?,
        logoPath: json['logoPath'] as String?,
      );

  /// Backup payload. Includes the password hash so the same login works on
  /// the device the backup is imported into.
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'phone': phone,
        'passwordHash': passwordHash,
        'businessName': businessName,
        'address': address,
        'logoPath': logoPath,
      };
}
