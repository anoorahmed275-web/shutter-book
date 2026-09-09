import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/payment.dart';
import '../services/api_client.dart';
import 'hive_boxes.dart';

Box<Payment> get _box => Hive.box<Payment>(HiveBoxes.payments);

/// Payments, backed by the PVGApp API with a Hive mirror.
class PaymentNotifier extends StateNotifier<List<Payment>> {
  PaymentNotifier(this._api) : super(_box.values.toList()) {
    _box.listenable().addListener(_refresh);
  }

  final ApiClient _api;

  void _refresh() => state = _box.values.toList();

  Future<void> refresh() async {
    try {
      final rows = await _api.listAll('/payments/');
      final items =
          rows.map((e) => Payment.fromJson(e as Map<String, dynamic>)).toList();
      await _box.clear();
      for (final p in items) {
        await _box.put(p.id, p);
      }
    } catch (e) {
      debugPrint('payment refresh failed: $e');
    }
  }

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
    unawaited(_push(payment));
    return payment;
  }

  List<Payment> forOrder(String orderId) =>
      _box.values.where((p) => p.orderId == orderId).toList()
        ..sort((a, b) => b.date.compareTo(a.date));

  double totalForOrder(String orderId) =>
      forOrder(orderId).fold(0.0, (sum, p) => sum + p.amount);

  Future<void> _push(Payment payment) async {
    try {
      await _api.post('/payments/', data: payment.toJson());
    } catch (e) {
      debugPrint('payment push failed: $e');
    }
  }

  @override
  void dispose() {
    _box.listenable().removeListener(_refresh);
    super.dispose();
  }
}

final paymentProvider = StateNotifierProvider<PaymentNotifier, List<Payment>>(
    (ref) => PaymentNotifier(ref.watch(apiClientProvider)));
