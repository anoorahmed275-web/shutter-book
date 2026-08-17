import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../../../domain/models/customer.dart';
import '../../../domain/repositories/customer_repository.dart';
import '../../sync/outbox_entry.dart';
import '../app_database.dart';
import '../mappers/customer_mapper.dart';

class CustomerRepositoryImpl implements CustomerRepository {
  final AppDatabase _db;
  final String Function() _newId;

  CustomerRepositoryImpl(this._db, {String Function() newId = _defaultNewId})
      : _newId = newId;

  static String _defaultNewId() => const Uuid().v4();

  static Map<String, dynamic> payload(Customer c) => {
        'id': c.id,
        'ownerId': c.ownerId,
        'name': c.name,
        'phone': c.phone,
        'notes': c.notes,
        'createdAt': c.createdAt.toUtc().toIso8601String(),
        'updatedAt': c.updatedAt.toUtc().toIso8601String(),
      };

  @override
  Stream<List<Customer>> watchAll() => _db.customerDao
      .watchAll()
      .map((rows) => rows.map(CustomerMapper.toDomain).toList());

  @override
  Stream<Map<String, Customer>> watchAllById() =>
      watchAll().map((list) => {for (final c in list) c.id: c});

  @override
  Future<Customer?> getById(String id) async {
    final row = await _db.customerDao.findById(id);
    return row == null ? null : CustomerMapper.toDomain(row);
  }

  @override
  Future<Customer> create({
    required String name,
    required String phone,
    String? notes,
    String? ownerId,
  }) async {
    final now = DateTime.now().toUtc();
    final customer = Customer(
      id: _newId(),
      ownerId: ownerId,
      name: name,
      phone: phone,
      notes: notes,
      createdAt: now,
      updatedAt: now,
    );

    await _db.transaction(() async {
      await _db.customerDao.insertRow(CustomerMapper.toInsertCompanion(customer));
      await _db.outboxDao.insertEntry(
        entityType: 'customer',
        entityId: customer.id,
        operation: OutboxOperation.create,
        payload: jsonEncode(payload(customer)),
        createdAt: now,
      );
    });

    return customer;
  }

  @override
  Future<void> update(Customer customer) async {
    final updated = customer.copyWith(updatedAt: DateTime.now().toUtc());

    await _db.transaction(() async {
      await _db.customerDao.updateRow(CustomerMapper.toUpdateCompanion(updated));
      await _db.outboxDao.insertEntry(
        entityType: 'customer',
        entityId: updated.id,
        operation: OutboxOperation.update,
        payload: jsonEncode(payload(updated)),
        createdAt: updated.updatedAt,
      );
    });
  }
}
