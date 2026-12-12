import 'package:flutter_test/flutter_test.dart';
import 'package:pvg_app/models/customer.dart';
import 'package:pvg_app/models/order.dart';
import 'package:pvg_app/models/payment.dart';
import 'package:pvg_app/models/user.dart';
import 'package:pvg_app/utils/invoice_pdf.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('builds a PDF invoice on the device', () async {
    final order = Order(
      id: 'o1',
      orderCode: 'PVG20260001',
      customerId: 'c1',
      eventTypes: const ['Wedding'],
      eventDate: DateTime(2026, 12, 20),
      venue: 'Hall',
      totalAmount: 50000,
      advanceAmount: 10000,
      notes: 'Bring drone',
    );
    final bytes = await InvoicePdf.build(
      order: order,
      customer: Customer(id: 'c1', name: 'Ravi', phone: '111'),
      payments: [
        Payment(
            id: 'p1',
            orderId: 'o1',
            amount: 5000,
            type: PaymentType.balance,
            method: 'UPI'),
      ],
      studio: User(
          id: 'u',
          name: 'Owner',
          email: 'a@b.com',
          phone: '9',
          passwordHash: '',
          businessName: 'Studio'),
    );
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    expect(bytes.length, greaterThan(1000));
  });
}
