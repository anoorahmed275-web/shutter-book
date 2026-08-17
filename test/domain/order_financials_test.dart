import 'package:flutter_test/flutter_test.dart';
import 'package:shutterbook/domain/models/money.dart';
import 'package:shutterbook/domain/models/order.dart';
import 'package:shutterbook/domain/models/payment.dart';
import 'package:shutterbook/domain/order_financials.dart';

Order _order(Money total) {
  final now = DateTime.utc(2026, 1, 1);
  return Order(
    id: 'order-1',
    customerId: 'customer-1',
    eventTypes: const ['Wedding'],
    eventDate: now,
    totalAmount: total,
    createdAt: now,
    updatedAt: now,
  );
}

Payment _payment(int paise, PaymentType type) {
  final now = DateTime.utc(2026, 1, 2);
  return Payment(
    id: 'payment-${paise}_${type.name}',
    orderId: 'order-1',
    amount: Money(paise),
    date: now,
    type: type,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  group('OrderFinancials — pure math, no persistence', () {
    test('advance-only: balance is total minus the advance payment (F6 resolved)', () {
      final financials = OrderFinancials.of(
        _order(const Money(500000)),
        [_payment(200000, PaymentType.advance)],
      );

      expect(financials.paid.paise, 200000);
      expect(financials.balance.paise, 300000);
      expect(financials.hasOutstandingBalance, isTrue);
    });

    test('advance + one partial balance payment', () {
      final financials = OrderFinancials.of(
        _order(const Money(500000)),
        [
          _payment(200000, PaymentType.advance),
          _payment(100000, PaymentType.balance),
        ],
      );

      expect(financials.paid.paise, 300000);
      expect(financials.balance.paise, 200000);
    });

    test('full payment settles balance to exactly zero', () {
      final financials = OrderFinancials.of(
        _order(const Money(500000)),
        [
          _payment(200000, PaymentType.advance),
          _payment(300000, PaymentType.balance),
        ],
      );

      expect(financials.balance.paise, 0);
      expect(financials.isPaidInFull, isTrue);
      expect(financials.isOverpaid, isFalse);
      expect(financials.hasOutstandingBalance, isFalse);
    });

    test('overpayment yields a negative balance and isOverpaid == true', () {
      final financials = OrderFinancials.of(
        _order(const Money(500000)),
        [
          _payment(200000, PaymentType.advance),
          _payment(400000, PaymentType.balance),
        ],
      );

      expect(financials.balance.paise, -100000);
      expect(financials.isOverpaid, isTrue);
      expect(financials.isPaidInFull, isTrue);
    });

    test('no payments at all: full balance outstanding', () {
      final financials = OrderFinancials.of(_order(const Money(500000)), const []);

      expect(financials.paid.paise, 0);
      expect(financials.balance.paise, 500000);
      expect(financials.hasOutstandingBalance, isTrue);
    });
  });
}
