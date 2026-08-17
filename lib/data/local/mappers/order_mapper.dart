import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../domain/models/money.dart';
import '../../../domain/models/order.dart';
import '../app_database.dart';

/// The only place `OrderRow` (drift) <-> `Order` (domain) translation
/// happens: JSON encode/decode for `eventTypes`/`documents`, snake_case
/// TEXT <-> `PipelineStatus`, and paise <-> [Money].
class OrderMapper {
  const OrderMapper._();

  static List<String> _decodeStringList(String json) =>
      (jsonDecode(json) as List<dynamic>).cast<String>();

  static String _encodeStringList(List<String> values) => jsonEncode(values);

  static Order toDomain(OrderRow row) => Order(
        id: row.id,
        ownerId: row.ownerId,
        customerId: row.customerId,
        eventTypes: _decodeStringList(row.eventTypesJson),
        eventDate: DateTime.fromMillisecondsSinceEpoch(row.eventDate, isUtc: true),
        venue: row.venue,
        totalAmount: Money(row.totalPaise),
        notes: row.notes,
        pipelineStatus: PipelineStatusX.fromStorageValue(row.pipelineStatus),
        documents: _decodeStringList(row.documentsJson),
        createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt, isUtc: true),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(row.updatedAt, isUtc: true),
      );

  static OrdersCompanion toInsertCompanion(Order order) => OrdersCompanion.insert(
        id: order.id,
        ownerId: Value(order.ownerId),
        customerId: order.customerId,
        eventTypesJson: _encodeStringList(order.eventTypes),
        eventDate: order.eventDate.toUtc().millisecondsSinceEpoch,
        venue: Value(order.venue),
        totalPaise: order.totalAmount.paise,
        notes: Value(order.notes),
        pipelineStatus: order.pipelineStatus.storageValue,
        documentsJson: _encodeStringList(order.documents),
        createdAt: order.createdAt.toUtc().millisecondsSinceEpoch,
        updatedAt: order.updatedAt.toUtc().millisecondsSinceEpoch,
      );

  static OrdersCompanion toUpdateCompanion(Order order) => OrdersCompanion(
        id: Value(order.id),
        ownerId: Value(order.ownerId),
        customerId: Value(order.customerId),
        eventTypesJson: Value(_encodeStringList(order.eventTypes)),
        eventDate: Value(order.eventDate.toUtc().millisecondsSinceEpoch),
        venue: Value(order.venue),
        totalPaise: Value(order.totalAmount.paise),
        notes: Value(order.notes),
        pipelineStatus: Value(order.pipelineStatus.storageValue),
        documentsJson: Value(_encodeStringList(order.documents)),
        updatedAt: Value(order.updatedAt.toUtc().millisecondsSinceEpoch),
      );
}
