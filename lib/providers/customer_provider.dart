import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/customer.dart';
import '../utils/validators.dart';
import 'hive_boxes.dart';

Box<Customer> get _box => Hive.box<Customer>(HiveBoxes.customers);

/// Customers, stored on-device in Hive.
class CustomerNotifier extends StateNotifier<List<Customer>> {
  CustomerNotifier() : super(_box.values.toList()) {
    _box.listenable().addListener(_refresh);
  }

  void _refresh() => state = _box.values.toList();

  Customer add({required String name, required String phone, String? notes}) {
    final customer = Customer(
      id: const Uuid().v4(),
      name: name,
      phone: phone,
      notes: notes,
    );
    _box.put(customer.id, customer);
    return customer;
  }

  void update(Customer customer) {
    _box.put(customer.id, customer);
  }

  void remove(String customerId) {
    _box.delete(customerId);
  }

  Customer? byId(String id) => _box.get(id);

  /// The customer with the same phone number (formatting and a country-code
  /// prefix are ignored), optionally skipping [exceptId].
  Customer? findByPhone(String phone, {String? exceptId}) {
    for (final c in _box.values) {
      if (c.id != exceptId && Validators.samePhone(c.phone, phone)) return c;
    }
    return null;
  }

  @override
  void dispose() {
    _box.listenable().removeListener(_refresh);
    super.dispose();
  }
}

final customerProvider =
    StateNotifierProvider<CustomerNotifier, List<Customer>>(
        (ref) => CustomerNotifier());
