import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/order.dart';
import '../services/api_client.dart';
import 'hive_boxes.dart';

Box<Order> get _box => Hive.box<Order>(HiveBoxes.orders);

/// Orders (bookings), backed by the PVGApp API with a Hive mirror. The backend
/// assigns the authoritative order code (PVG{year}{seq}); locally we show a
/// provisional code immediately and reconcile with the server's on save.
class OrderNotifier extends StateNotifier<List<Order>> {
  OrderNotifier(this._api) : super(_box.values.toList()) {
    _box.listenable().addListener(_refresh);
  }

  final ApiClient _api;

  void _refresh() => state = _box.values.toList();

  Future<void> refresh() async {
    try {
      final rows = await _api.listAll('/orders/');
      final items =
          rows.map((e) => Order.fromJson(e as Map<String, dynamic>)).toList();
      await _box.clear();
      for (final o in items) {
        await _box.put(o.id, o);
      }
    } catch (e) {
      debugPrint('order refresh failed: $e');
    }
  }

  /// Provisional booking code shown before the server responds. The backend
  /// generates the authoritative one; this only avoids a blank field.
  String nextOrderCode() {
    final year = DateTime.now().year;
    final seq = _box.length + 1;
    return 'PVG$year${seq.toString().padLeft(4, '0')}';
  }

  Order add({
    required String customerId,
    required List<String> eventTypes,
    required DateTime eventDate,
    String? venue,
    required double totalAmount,
    required double advanceAmount,
    String? notes,
    List<String>? documents,
    DateTime? bookingDate,
    List<String>? services,
    List<EventItem>? events,
    PipelineStatus pipelineStatus = PipelineStatus.booked,
  }) {
    final order = Order(
      id: const Uuid().v4(),
      orderCode: nextOrderCode(),
      customerId: customerId,
      eventTypes: eventTypes,
      eventDate: eventDate,
      venue: venue,
      totalAmount: totalAmount,
      advanceAmount: advanceAmount,
      notes: notes,
      documents: documents,
      bookingDate: bookingDate ?? DateTime.now(),
      services: services,
      events: events,
      pipelineStatus: pipelineStatus,
    );
    _box.put(order.id, order);
    unawaited(_create(order));
    return order;
  }

  /// POSTs a new order and reconciles the local copy with the server's
  /// (authoritative orderCode / balance / timestamps).
  Future<void> _create(Order order) async {
    try {
      final res = await _api.post('/orders/', data: order.toJson());
      if (res.statusCode == 201 && res.data is Map) {
        final server = Order.fromJson(res.data as Map<String, dynamic>);
        await _box.put(server.id, server);
      }
    } catch (e) {
      debugPrint('order create failed: $e');
    }
  }

  /// Applies edits from the booking form to an existing order in place.
  void edit(
    Order order, {
    required String customerId,
    required List<String> eventTypes,
    required DateTime eventDate,
    String? venue,
    required double totalAmount,
    required double advanceAmount,
    String? notes,
    List<String>? documents,
    List<String>? services,
    List<EventItem>? events,
  }) {
    order
      ..customerId = customerId
      ..eventTypes = eventTypes
      ..eventDate = eventDate
      ..venue = venue
      ..totalAmount = totalAmount
      ..advanceAmount = advanceAmount
      ..notes = notes
      ..documents = documents
      ..services = services
      ..events = events;
    _box.put(order.id, order);
    unawaited(_patch(order));
  }

  void updateStatus(String orderId, PipelineStatus status) {
    final order = _box.get(orderId);
    if (order == null) return;
    order.pipelineStatus = status;
    order.save();
    unawaited(_safe(() => _api.patch('/orders/$orderId/',
        data: {'pipelineStatus': status.name})));
  }

  void update(Order order) {
    _box.put(order.id, order);
    unawaited(_patch(order));
  }

  Order? byId(String id) => _box.get(id);

  List<Order> forCustomer(String customerId) =>
      _box.values.where((o) => o.customerId == customerId).toList();

  Future<void> _patch(Order order) =>
      _safe(() => _api.patch('/orders/${order.id}/', data: order.toJson()));

  Future<void> _safe(Future<void> Function() op) async {
    try {
      await op();
    } catch (e) {
      debugPrint('order push failed: $e');
    }
  }

  @override
  void dispose() {
    _box.listenable().removeListener(_refresh);
    super.dispose();
  }
}

final orderProvider =
    StateNotifierProvider<OrderNotifier, List<Order>>(
        (ref) => OrderNotifier(ref.watch(apiClientProvider)));
