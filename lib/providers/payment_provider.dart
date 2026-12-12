import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/payment.dart';
import 'hive_boxes.dart';

Box<Payment> get _box => Hive.box<Payment>(HiveBoxes.payments);

/// Payments, stored on-device in Hive.
class PaymentNotifier extends StateNotifier<List<Payment>> {
  PaymentNotifier() : super(_box.values.toList()) {
    _box.listenable().addListener(_refresh);
  }

  void _refresh() => state = _box.values.toList();

  Payment add({
    required String orderId,
    required double amount,
    required PaymentType type,
    DateTime? date,
    String method = 'Cash',
    String? note,
  }) {
    final payment = Payment(
      id: const Uuid().v4(),
      orderId: orderId,
      amount: amount,
      type: type,
      date: date,
      method: method,
      note: note,
    );
    _box.put(payment.id, payment);
    return payment;
  }

  List<Payment> forOrder(String orderId) =>
      _box.values.where((p) => p.orderId == orderId).toList()
        ..sort((a, b) => b.date.compareTo(a.date));

  double totalForOrder(String orderId) =>
      forOrder(orderId).fold(0.0, (sum, p) => sum + p.amount);

  @override
  void dispose() {
    _box.listenable().removeListener(_refresh);
    super.dispose();
  }
}

final paymentProvider = StateNotifierProvider<PaymentNotifier, List<Payment>>(
    (ref) => PaymentNotifier());
