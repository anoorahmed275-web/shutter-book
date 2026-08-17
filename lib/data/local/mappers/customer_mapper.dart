import 'package:drift/drift.dart';

import '../../../domain/models/customer.dart';
import '../app_database.dart';

/// The only place `CustomerRow` (drift) <-> `Customer` (domain) translation
/// happens.
class CustomerMapper {
  const CustomerMapper._();

  static Customer toDomain(CustomerRow row) => Customer(
        id: row.id,
        ownerId: row.ownerId,
        name: row.name,
        phone: row.phone,
        notes: row.notes,
        createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt, isUtc: true),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(row.updatedAt, isUtc: true),
      );

  static CustomersCompanion toInsertCompanion(Customer customer) =>
      CustomersCompanion.insert(
        id: customer.id,
        ownerId: Value(customer.ownerId),
        name: customer.name,
        phone: customer.phone,
        notes: Value(customer.notes),
        createdAt: customer.createdAt.toUtc().millisecondsSinceEpoch,
        updatedAt: customer.updatedAt.toUtc().millisecondsSinceEpoch,
      );

  static CustomersCompanion toUpdateCompanion(Customer customer) =>
      CustomersCompanion(
        id: Value(customer.id),
        ownerId: Value(customer.ownerId),
        name: Value(customer.name),
        phone: Value(customer.phone),
        notes: Value(customer.notes),
        updatedAt: Value(customer.updatedAt.toUtc().millisecondsSinceEpoch),
      );
}
