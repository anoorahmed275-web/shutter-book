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
  OrderNotifier(this._api) : super(_visibleOrders()) {
    _purgeExpired();
    _box.listenable().addListener(_refresh);
  }

  final ApiClient _api;

  /// How long a deleted order stays in the Recycle Bin before it is purged.
  static const recycleBinRetention = Duration(days: 30);

  /// Live orders (everything not in the Recycle Bin). All screens watch this,
  /// so soft-deleted orders disappear from the app automatically.
  static List<Order> _visibleOrders() =>
      _box.values.where((o) => o.deletedAt == null).toList();

  void _refresh() => state = _visibleOrders();

  /// Orders currently in the Recycle Bin, most recently deleted first.
  List<Order> get deletedOrders =>
      _box.values.where((o) => o.deletedAt != null).toList()
        ..sort((a, b) => b.deletedAt!.compareTo(a.deletedAt!));

  /// Days left before a binned order is auto-purged (0 = due now).
  int daysLeftInBin(Order order) {
    if (order.deletedAt == null) return 0;
    final purgeOn = order.deletedAt!.add(recycleBinRetention);
    return purgeOn.difference(DateTime.now()).inDays.clamp(0, 30);
  }

  /// Permanently removes bin items whose 30-day retention has elapsed.
  void _purgeExpired() {
    final cutoff = DateTime.now().subtract(recycleBinRetention);
    final expired = _box.values
        .where((o) => o.deletedAt != null && o.deletedAt!.isBefore(cutoff))
        .map((o) => o.id)
        .toList();
    for (final id in expired) {
      deleteForever(id);
    }
  }

  Future<void> refresh() async {
    try {
      final rows = await _api.listAll('/orders/');
      // Parse each row independently so one malformed order can't discard the
      // whole list. Bad rows are logged and skipped instead of aborting sync.
      final items = <Order>[];
      for (final e in rows) {
        try {
          items.add(Order.fromJson(e as Map<String, dynamic>));
        } catch (err) {
          debugPrint('order parse failed (skipped): $err\n  row: $e');
        }
      }
      debugPrint('orders fetched: ${rows.length}, parsed: ${items.length}');
      // Preserve the local Recycle Bin across the re-fetch: the server doesn't
      // track soft-deletes, so carry deletedAt over onto the refreshed copies
      // and keep any bin items the server no longer returns.
      final binned = _box.values.where((o) => o.deletedAt != null).toList();
      final binnedAt = {for (final o in binned) o.id: o.deletedAt};
      await _box.clear();
      final seen = <String>{};
      for (final o in items) {
        o.deletedAt = binnedAt[o.id];
        await _box.put(o.id, o);
        seen.add(o.id);
      }
      // Re-add bin items that vanished server-side so they aren't lost.
      for (final o in binned) {
        if (!seen.contains(o.id)) await _box.put(o.id, o);
      }
      _purgeExpired();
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
    unawaited(_safe(() => _api
        .patch('/orders/$orderId/', data: {'pipelineStatus': status.name})));
  }

  void update(Order order) {
    _box.put(order.id, order);
    unawaited(_patch(order));
  }

  /// Moves an order to the Recycle Bin (soft delete). The server copy is kept
  /// so it can be restored; it's only removed when permanently deleted.
  void delete(String orderId) {
    final order = _box.get(orderId);
    if (order == null || order.deletedAt != null) return;
    order.deletedAt = DateTime.now();
    order.save();
    _refresh();
  }

  /// Moves several orders to the Recycle Bin (bulk selection on Orders screen).
  void deleteMany(Iterable<String> orderIds) {
    for (final id in orderIds.toList()) {
      delete(id);
    }
  }

  /// Restores an order from the Recycle Bin back into the live list.
  void restore(String orderId) {
    final order = _box.get(orderId);
    if (order == null) return;
    order.deletedAt = null;
    order.save();
    _refresh();
  }

  /// Permanently deletes an order (locally and on the server). Used by the
  /// Recycle Bin's "Delete forever" and by the 30-day auto-purge.
  void deleteForever(String orderId) {
    if (!_box.containsKey(orderId)) return;
    _box.delete(orderId);
    unawaited(_safe(() => _api.delete('/orders/$orderId/')));
  }

  /// Permanently deletes everything in the Recycle Bin.
  void emptyRecycleBin() {
    for (final id in deletedOrders.map((o) => o.id).toList()) {
      deleteForever(id);
    }
  }

  Order? byId(String id) => _box.get(id);

  List<Order> forCustomer(String customerId) => _box.values
      .where((o) => o.customerId == customerId && o.deletedAt == null)
      .toList();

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

final orderProvider = StateNotifierProvider<OrderNotifier, List<Order>>(
    (ref) => OrderNotifier(ref.watch(apiClientProvider)));
