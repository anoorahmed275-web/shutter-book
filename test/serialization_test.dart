// Verifies the model <-> JSON contract against the exact shapes the PVGApp
// Django backend emits/accepts (camelCase keys; DRF renders decimals as
// strings). This runtime-proves the integration's riskiest layer without a
// device.

import 'package:flutter_test/flutter_test.dart';
import 'package:pvg_app/models/category.dart';
import 'package:pvg_app/models/customer.dart';
import 'package:pvg_app/models/order.dart';
import 'package:pvg_app/models/payment.dart';
import 'package:pvg_app/models/user.dart';

void main() {
  test('Order.fromJson parses a backend order payload', () {
    final json = {
      'id': 'f19fc474-eff5-4783-b539-a694bc1d163a',
      'customerId': '1b9d0000-0000-0000-0000-000000000001',
      'eventTypes': ['Wedding', 'Reception'],
      'eventDate': '2026-09-20T10:00:00Z',
      'venue': 'Taj Banquet Hall',
      'totalAmount': '120000.00', // DRF decimals arrive as strings
      'advanceAmount': '40000.00',
      'notes': null,
      'pipelineStatus': 'booked',
      'documents': null,
      'createdAt': '2026-08-29T17:00:00+05:30',
      'orderCode': 'PVG20260001',
      'bookingDate': null,
      'services': ['Photography', 'Drone'],
      'events': [
        {
          'date': '2026-09-20T10:00:00Z',
          'types': ['Wedding'],
          'services': ['Photography'],
          'venue': 'Taj Banquet Hall',
        }
      ],
      'balance': '80000.00',
    };
    final o = Order.fromJson(json);
    expect(o.orderCode, 'PVG20260001');
    expect(o.totalAmount, 120000.0);
    expect(o.advanceAmount, 40000.0);
    expect(o.balance, 80000.0);
    expect(o.pipelineStatus, PipelineStatus.booked);
    expect(o.eventTypes, ['Wedding', 'Reception']);
    expect(o.events!.length, 1);
    expect(o.events!.first.types, ['Wedding']);
  });

  test('Order.toJson emits camelCase keys and round-trips for backups', () {
    final o = Order(
      id: 'x',
      customerId: 'c1',
      eventTypes: const ['Wedding'],
      eventDate: DateTime.utc(2026, 9, 20, 10),
      totalAmount: 30000,
      advanceAmount: 10000,
      services: const ['Photography'],
    );
    final j = o.toJson();
    expect(j['customerId'], 'c1');
    expect(j['eventTypes'], ['Wedding']);
    expect(j['totalAmount'], 30000);
    expect(j['pipelineStatus'], 'booked');
    expect(j.containsKey('balance'), isFalse);
    // Backups keep the booking code, creation time and Recycle Bin state.
    o
      ..orderCode = 'PVG20260007'
      ..deletedAt = DateTime.utc(2026, 9, 21);
    final back = Order.fromJson(o.toJson());
    expect(back.orderCode, 'PVG20260007');
    expect(back.createdAt.toUtc(), o.createdAt.toUtc());
    expect(back.deletedAt, DateTime.utc(2026, 9, 21));
  });

  test('Payment round-trips advance/balance + string amount', () {
    final p = Payment.fromJson({
      'id': 'p1',
      'orderId': 'o1',
      'amount': '6000.00',
      'date': '2026-08-29T12:00:00Z',
      'type': 'advance',
      'method': 'UPI',
    });
    expect(p.amount, 6000.0);
    expect(p.type, PaymentType.advance);
    expect(p.method, 'UPI');
    expect(p.toJson()['orderId'], 'o1');
    expect(p.toJson()['type'], 'advance');
  });

  test('Category parses ARGB colorValue', () {
    final c = Category.fromJson({
      'id': 'cat1',
      'name': 'Wedding',
      'colorValue': 4285014198, // 0xFF6C4AB6
    });
    expect(c.name, 'Wedding');
    expect(c.colorValue, 4285014198);
    expect(c.toJson()['colorValue'], 4285014198);
  });

  test('Customer round-trips including client id', () {
    final c = Customer.fromJson({
      'id': 'cust1',
      'name': 'Priya K',
      'phone': '7776665551',
      'notes': 'engagement',
    });
    expect(c.name, 'Priya K');
    expect(c.toJson()['id'], 'cust1');
    expect(c.toJson()['notes'], 'engagement');
  });

  test('User.fromJson parses the login/me payload', () {
    final u = User.fromJson({
      'id': 'u1',
      'name': 'Prime Studio',
      'email': 'owner@pvgapp.test',
      'phone': '9998887770',
      'businessName': 'Prime Visuals & Graphics',
      'address': '12 MG Road',
      'logoPath': null,
      'displayBusinessName': 'Prime Visuals & Graphics',
      'emailVerified': true,
      'dateJoined': '2026-08-29T17:00:00+05:30',
    });
    expect(u.email, 'owner@pvgapp.test');
    expect(u.businessName, 'Prime Visuals & Graphics');
    expect(u.displayBusinessName, 'Prime Visuals & Graphics');
  });
}
