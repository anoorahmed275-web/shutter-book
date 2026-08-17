import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../../../domain/models/customer.dart';
import '../../../domain/models/money.dart';
import '../../../domain/models/order.dart';
import '../../../domain/models/payment.dart';
import '../../../domain/repositories/order_repository.dart';
import '../../sync/outbox_entry.dart';
import '../app_database.dart';
import '../mappers/customer_mapper.dart';
import '../mappers/order_mapper.dart';
import '../mappers/payment_mapper.dart';
import 'customer_repository_impl.dart';
import 'payment_repository_impl.dart';

class OrderRepositoryImpl implements OrderRepository {
  final AppDatabase _db;
  final String Function() _newId;

  OrderRepositoryImpl(this._db, {String Function() newId = _defaultNewId})
      : _newId = newId;

  static String _defaultNewId() => const Uuid().v4();

  Map<String, dynamic> _orderPayload(Order o) => {
        'id': o.id,
        'ownerId': o.ownerId,
        'customerId': o.customerId,
        'eventTypes': o.eventTypes,
        'eventDate': o.eventDate.toUtc().toIso8601String(),
        'venue': o.venue,
        'totalPaise': o.totalAmount.paise,
        'notes': o.notes,
        'pipelineStatus': o.pipelineStatus.storageValue,
        'documents': o.documents,
        'createdAt': o.createdAt.toUtc().toIso8601String(),
        'updatedAt': o.updatedAt.toUtc().toIso8601String(),
      };

  @override
  Stream<List<Order>> watchAll() =>
      _db.orderDao.watchAll().map((rows) => rows.map(OrderMapper.toDomain).toList());

  @override
  Stream<List<Order>> watchForCustomer(String customerId) => _db.orderDao
      .watchForCustomer(customerId)
      .map((rows) => rows.map(OrderMapper.toDomain).toList());

  @override
  Future<Order?> getById(String id) async {
    final row = await _db.orderDao.findById(id);
    return row == null ? null : OrderMapper.toDomain(row);
  }

  @override
  Future<Order> create({
    required String customerId,
    required List<String> eventTypes,
    required DateTime eventDate,
    String? venue,
    required Money totalAmount,
    Money advanceAmount = const Money.zero(),
    String? notes,
    List<String> documents = const [],
    String? ownerId,
  }) async {
    final now = DateTime.now().toUtc();
    final order = Order(
      id: _newId(),
      ownerId: ownerId,
      customerId: customerId,
      eventTypes: eventTypes,
      eventDate: eventDate.toUtc(),
      venue: venue,
      totalAmount: totalAmount,
      notes: notes,
      documents: documents,
      createdAt: now,
      updatedAt: now,
    );

    await _db.transaction(() async {
      await _insertOrderAndOutbox(order, now);
      if (advanceAmount.isPositive) {
        await _insertAdvancePayment(order, advanceAmount, now, ownerId);
      }
    });

    return order;
  }

  @override
  Future<({Customer customer, Order order})> createWithNewCustomer({
    required String customerName,
    required String customerPhone,
    String? customerNotes,
    required List<String> eventTypes,
    required DateTime eventDate,
    String? venue,
    required Money totalAmount,
    Money advanceAmount = const Money.zero(),
    String? notes,
    List<String> documents = const [],
    String? ownerId,
  }) async {
    final now = DateTime.now().toUtc();
    final customer = Customer(
      id: _newId(),
      ownerId: ownerId,
      name: customerName,
      phone: customerPhone,
      notes: customerNotes,
      createdAt: now,
      updatedAt: now,
    );
    final order = Order(
      id: _newId(),
      ownerId: ownerId,
      customerId: customer.id,
      eventTypes: eventTypes,
      eventDate: eventDate.toUtc(),
      venue: venue,
      totalAmount: totalAmount,
      notes: notes,
      documents: documents,
      createdAt: now,
      updatedAt: now,
    );

    await _db.transaction(() async {
      await _db.customerDao.insertRow(CustomerMapper.toInsertCompanion(customer));
      await _db.outboxDao.insertEntry(
        entityType: 'customer',
        entityId: customer.id,
        operation: OutboxOperation.create,
        payload: jsonEncode(CustomerRepositoryImpl.payload(customer)),
        createdAt: now,
      );

      // Order insert happens inside the SAME transaction as the customer
      // insert above — if this throws (e.g. a constraint violation), drift
      // rolls back the whole transaction, so the customer row above is
      // rolled back too. This is the atomicity fix for the non-atomic
      // two-step write at new_booking_form.dart:89-111.
      await _insertOrderAndOutbox(order, now);

      if (advanceAmount.isPositive) {
        await _insertAdvancePayment(order, advanceAmount, now, ownerId);
      }
    });

    return (customer: customer, order: order);
  }

  Future<void> _insertOrderAndOutbox(Order order, DateTime now) async {
    await _db.orderDao.insertRow(OrderMapper.toInsertCompanion(order));
    await _db.outboxDao.insertEntry(
      entityType: 'order',
      entityId: order.id,
      operation: OutboxOperation.create,
      payload: jsonEncode(_orderPayload(order)),
      createdAt: now,
    );
  }

  Future<void> _insertAdvancePayment(
    Order order,
    Money advanceAmount,
    DateTime now,
    String? ownerId,
  ) async {
    final advance = Payment(
      id: _newId(),
      ownerId: ownerId,
      orderId: order.id,
      amount: advanceAmount,
      date: now,
      type: PaymentType.advance,
      createdAt: now,
      updatedAt: now,
    );
    await _db.paymentDao.insertRow(PaymentMapper.toInsertCompanion(advance));
    await _db.outboxDao.insertEntry(
      entityType: 'payment',
      entityId: advance.id,
      operation: OutboxOperation.create,
      payload: jsonEncode(PaymentRepositoryImpl.payload(advance)),
      createdAt: now,
    );
  }

  @override
  Future<void> updateStatus(String orderId, PipelineStatus status) async {
    final existing = await _db.orderDao.findById(orderId);
    if (existing == null) {
      throw StateError('updateStatus: no order with id $orderId');
    }
    final updated = OrderMapper.toDomain(existing)
        .copyWith(pipelineStatus: status, updatedAt: DateTime.now().toUtc());
    await _writeUpdate(updated);
  }

  @override
  Future<void> update(Order order) async {
    final updated = order.copyWith(updatedAt: DateTime.now().toUtc());
    await _writeUpdate(updated);
  }

  Future<void> _writeUpdate(Order updated) async {
    await _db.transaction(() async {
      await _db.orderDao.updateRow(OrderMapper.toUpdateCompanion(updated));
      await _db.outboxDao.insertEntry(
        entityType: 'order',
        entityId: updated.id,
        operation: OutboxOperation.update,
        payload: jsonEncode(_orderPayload(updated)),
        createdAt: updated.updatedAt,
      );
    });
  }
}
