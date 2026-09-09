import '../models/customer.dart';
import '../models/order.dart';
import '../models/payment.dart';
import 'format.dart';

/// Builds a plain-text invoice for a single order, ready to be shared via
/// WhatsApp / any messaging app or copied to the clipboard.
///
/// Kept dependency-free (no url_launcher/share_plus) so it works in the
/// offline prototype — the calling screen decides how to hand the text off.
class Invoice {
  Invoice._();

  static String forOrder({
    required Order order,
    required Customer? customer,
    required List<Payment> payments,
    String? businessName,
  }) {
    final paid = order.advanceAmount +
        payments
            .where((p) => p.orderId == order.id)
            .fold(0.0, (s, p) => s + p.amount);
    final balance = order.totalAmount - paid;

    final b = StringBuffer();
    b.writeln('🧾 *INVOICE*');
    if (businessName != null && businessName.trim().isNotEmpty) {
      b.writeln(businessName.trim());
    }
    b.writeln('');
    if (customer != null) {
      b.writeln('Customer: ${customer.name}');
      if (customer.phone.isNotEmpty) b.writeln('Phone: ${customer.phone}');
      b.writeln('');
    }
    if (order.eventTypes.isNotEmpty) {
      b.writeln('Order: ${order.eventTypes.join(', ')}');
    }
    b.writeln('Event Date: ${Fmt.dayMonthYear.format(order.eventDate)}');
    if (order.venue != null && order.venue!.trim().isNotEmpty) {
      b.writeln('Venue: ${order.venue!.trim()}');
    }
    b.writeln('');
    b.writeln('Total: ${Fmt.money(order.totalAmount)}');
    b.writeln('Paid: ${Fmt.money(paid)}');
    b.writeln('Balance: ${Fmt.money(balance)}');

    final ordered = payments.where((p) => p.orderId == order.id).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    if (ordered.isNotEmpty) {
      b.writeln('');
      b.writeln('*Payments*');
      for (final p in ordered) {
        final label = p.type == PaymentType.advance ? 'Advance' : 'Balance';
        b.writeln(
            '• ${Fmt.dayMonthYear.format(p.date)} — ${Fmt.money(p.amount)} ($label)');
        // Include the payment's note, if any, on the next line.
        if (p.note != null && p.note!.trim().isNotEmpty) {
          b.writeln('   ↳ ${p.note!.trim()}');
        }
      }
    }
    // Order-level notes.
    if (order.notes != null && order.notes!.trim().isNotEmpty) {
      b.writeln('');
      b.writeln('*Notes*');
      b.writeln(order.notes!.trim());
    }
    b.writeln('');
    b.writeln(balance > 0
        ? 'Kindly clear the outstanding balance of ${Fmt.money(balance)}. Thank you!'
        : 'Payment complete. Thank you!');
    return b.toString();
  }
}
