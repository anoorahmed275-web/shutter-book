import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/customer.dart';
import '../services/api_client.dart';
import 'hive_boxes.dart';

Box<Customer> get _box => Hive.box<Customer>(HiveBoxes.customers);

/// Customers, backed by the PVGApp API. The Hive box is a local mirror kept in
/// sync with the backend: [refresh] pulls the owner's customers, and each
/// mutation writes to the box optimistically then pushes to the API.
class CustomerNotifier extends StateNotifier<List<Customer>> {
  CustomerNotifier(this._api) : super(_box.values.toList()) {
    _box.listenable().addListener(_refresh);
  }

  final ApiClient _api;

  void _refresh() => state = _box.values.toList();

  /// Pulls all customers from the backend into the local mirror.
  Future<void> refresh() async {
    try {
      final rows = await _api.listAll('/customers/');
      final items = rows
          .map((e) => Customer.fromJson(e as Map<String, dynamic>))
          .toList();
      await _box.clear();
      for (final c in items) {
        await _box.put(c.id, c);
      }
    } catch (e) {
      debugPrint('customer refresh failed: $e');
    }
  }

  Customer add({required String name, required String phone, String? notes}) {
    final customer = Customer(
      id: const Uuid().v4(),
      name: name,
      phone: phone,
      notes: notes,
    );
    _box.put(customer.id, customer);
    unawaited(_push('/customers/', customer.toJson(), post: true));
    return customer;
  }

  void update(Customer customer) {
    _box.put(customer.id, customer);
    unawaited(_push('/customers/${customer.id}/', customer.toJson()));
  }

  Customer? byId(String id) => _box.get(id);

  Future<void> _push(String path, Map<String, dynamic> data,
      {bool post = false}) async {
    try {
      post
          ? await _api.post(path, data: data)
          : await _api.patch(path, data: data);
    } catch (e) {
      debugPrint('customer push failed ($path): $e');
    }
  }

  @override
  void dispose() {
    _box.listenable().removeListener(_refresh);
    super.dispose();
  }
}

final customerProvider =
    StateNotifierProvider<CustomerNotifier, List<Customer>>(
        (ref) => CustomerNotifier(ref.watch(apiClientProvider)));
