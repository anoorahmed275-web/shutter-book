// Smoke tests for ShutterBook. These validate pure logic that does not require
// Hive to be initialised (Hive-backed widgets need a temp dir + adapters, which
// is out of scope for a fast unit test here).

import 'package:flutter_test/flutter_test.dart';
import 'package:shutterbook/models/order.dart';
import 'package:shutterbook/utils/pipeline_status.dart';

void main() {
  test('Order.balance = total - advance', () {
    final order = Order(
      id: '1',
      customerId: 'c1',
      eventTypes: const ['Wedding'],
      totalAmount: 10000,
      advanceAmount: 2000,
    );
    expect(order.balance, 8000);
  });

  test('PipelineStatus.next advances through the ordered stages', () {
    expect(PipelineStatus.booked.next, PipelineStatus.shootDone);
    expect(PipelineStatus.ready.next, PipelineStatus.delivered);
    expect(PipelineStatus.delivered.next, isNull);
  });

  test('PipelineStatus has a human label for every stage', () {
    for (final s in PipelineStatusX.ordered) {
      expect(s.label, isNotEmpty);
    }
  });
}
