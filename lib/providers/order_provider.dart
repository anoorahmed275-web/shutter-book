import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/order.dart';
import 'hive_boxes.dart';

Box<Order> get _box => Hive.box<Order>(HiveBoxes.orders);

class OrderNotifier extends StateNotifier<List<Order>> {
  OrderNotifier() : super(_box.values.toList()) {
    _box.listenable().addListener(_refresh);
  }

  void _refresh() => state = _box.values.toList();

  Order add({
    required String customerId,
    required List<String> eventTypes,
    required DateTime eventDate,
    String? venue,
    required double totalAmount,
    required double advanceAmount,
    String? notes,
    List<String>? documents,
  }) {
    final order = Order(
      id: const Uuid().v4(),
      customerId: customerId,
      eventTypes: eventTypes,
      eventDate: eventDate,
      venue: venue,
      totalAmount: totalAmount,
      advanceAmount: advanceAmount,
      notes: notes,
      documents: documents,
    );
    _box.put(order.id, order);
    return order;
  }

  void updateStatus(String orderId, PipelineStatus status) {
    final order = _box.get(orderId);
    if (order == null) return;
    order.pipelineStatus = status;
    order.save();
  }

  /// Advances balance bookkeeping when a payment is logged elsewhere —
  /// order.advanceAmount is only touched at creation; ongoing payments are
  /// tracked in the Payment box and summed against totalAmount.
  void update(Order order) => _box.put(order.id, order);

  Order? byId(String id) => _box.get(id);

  List<Order> forCustomer(String customerId) =>
      _box.values.where((o) => o.customerId == customerId).toList();

  @override
  void dispose() {
    _box.listenable().removeListener(_refresh);
    super.dispose();
  }
}

final orderProvider =
    StateNotifierProvider<OrderNotifier, List<Order>>((ref) => OrderNotifier());
