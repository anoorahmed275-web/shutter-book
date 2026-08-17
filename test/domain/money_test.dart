import 'package:flutter_test/flutter_test.dart';
import 'package:shutterbook/domain/models/money.dart';

void main() {
  group('Money', () {
    test('addition and subtraction stay in integer paise', () {
      const a = Money(150000); // ₹1,500.00
      const b = Money(50000); // ₹500.00

      expect((a + b).paise, 200000);
      expect((a - b).paise, 100000);
    });

    test('comparison operators', () {
      const a = Money(100);
      const b = Money(200);

      expect(a < b, isTrue);
      expect(b > a, isTrue);
      expect(a <= const Money(100), isTrue);
      expect(b >= const Money(200), isTrue);
    });

    test('isPositive / isZero / isZeroOrNegative', () {
      expect(const Money(1).isPositive, isTrue);
      expect(const Money(0).isZero, isTrue);
      expect(const Money(0).isZeroOrNegative, isTrue);
      expect(const Money(-1).isZeroOrNegative, isTrue);
      expect(const Money(-1).isPositive, isFalse);
    });

    test('equality is value-based', () {
      expect(const Money(500), equals(const Money(500)));
      expect(const Money(500) == const Money(501), isFalse);
    });

    test('format() rounds to the nearest rupee and uses the ₹ symbol', () {
      expect(const Money(150000).format(), contains('1,500'));
      expect(const Money(150000).format(), contains('₹'));
      // 49 paise rounds down, 50 paise rounds up — matches
      // NumberFormat's own half-up rounding for decimalDigits: 0.
      expect(const Money(100049).format(), contains('1,000'));
      expect(const Money(100050).format(), contains('1,001'));
    });

    test('negative amounts format without crashing (overpayment case)', () {
      const overpaid = Money(-5000);
      expect(overpaid.format(), isNotEmpty);
    });
  });
}
