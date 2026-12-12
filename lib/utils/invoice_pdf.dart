import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/customer.dart';
import '../models/order.dart';
import '../models/payment.dart';
import '../models/user.dart';
import 'format.dart';

/// Builds the invoice PDF for one order on the device. The bundled DejaVu Sans
/// font is used because the PDF base fonts have no ₹ glyph.
class InvoicePdf {
  InvoicePdf._();

  static const _brand = PdfColor.fromInt(0xFF6B4FBB);
  static const _muted = PdfColor.fromInt(0xFF6B6B7B);
  static const _line = PdfColor.fromInt(0xFFE4E1EE);
  static const _tint = PdfColor.fromInt(0xFFF3F0FA);
  static const _success = PdfColor.fromInt(0xFF2E7D32);
  static const _danger = PdfColor.fromInt(0xFFC62828);

  static pw.ThemeData? _theme;

  static Future<pw.ThemeData> _loadTheme() async {
    if (_theme != null) return _theme!;
    final regular =
        pw.Font.ttf(await rootBundle.load('assets/fonts/DejaVuSans.ttf'));
    final bold =
        pw.Font.ttf(await rootBundle.load('assets/fonts/DejaVuSans-Bold.ttf'));
    return _theme = pw.ThemeData.withFont(base: regular, bold: bold);
  }

  static Future<Uint8List> build({
    required Order order,
    required Customer? customer,
    required List<Payment> payments,
    required User? studio,
  }) async {
    final theme = await _loadTheme();

    final orderPayments = payments.where((p) => p.orderId == order.id).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final paid =
        order.advanceAmount + orderPayments.fold(0.0, (s, p) => s + p.amount);
    final balance = order.totalAmount - paid;

    final studioName = studio?.displayBusinessName ?? 'PVG App';
    final code = order.orderCode.isEmpty ? order.id : order.orderCode;

    final doc = pw.Document(title: 'Invoice $code', author: studioName);
    doc.addPage(
      pw.MultiPage(
        theme: theme,
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (context) => [
          // --- Header: studio + invoice meta ---
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(studioName,
                        style: const pw.TextStyle(
                            fontSize: 20,
                            fontWeight: pw.FontWeight.bold,
                            color: _brand)),
                    if (_has(studio?.address))
                      _muted10(studio!.address!.trim()),
                    if (_has(studio?.phone)) _muted10(studio!.phone.trim()),
                    if (_has(studio?.email)) _muted10(studio!.email.trim()),
                  ],
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('INVOICE',
                      style: const pw.TextStyle(
                          fontSize: 22,
                          fontWeight: pw.FontWeight.bold,
                          letterSpacing: 2)),
                  pw.SizedBox(height: 4),
                  _muted10('No. $code'),
                  _muted10('Date: ${Fmt.dayMonthYear.format(DateTime.now())}'),
                  if (order.bookingDate != null)
                    _muted10(
                        'Booked: ${Fmt.dayMonthYear.format(order.bookingDate!)}'),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Divider(color: _line, thickness: 1),
          pw.SizedBox(height: 12),

          // --- Bill to ---
          pw.Text('BILL TO',
              style: const pw.TextStyle(
                  fontSize: 9, color: _muted, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 4),
          pw.Text(customer?.name ?? 'Customer',
              style: const pw.TextStyle(
                  fontSize: 13, fontWeight: pw.FontWeight.bold)),
          if (_has(customer?.phone)) _muted10(customer!.phone),
          pw.SizedBox(height: 18),

          // --- Events ---
          _sectionTitle('Event Details'),
          pw.TableHelper.fromTextArray(
            headers: ['Date', 'Event', 'Services', 'Venue'],
            data: [
              for (final e in order.eventLines)
                [
                  Fmt.dayMonthYear.format(e.date),
                  e.label,
                  e.services.isEmpty ? '-' : e.services.join(', '),
                  _has(e.venue) ? e.venue!.trim() : '-',
                ],
            ],
            border: null,
            headerStyle: const pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: _brand),
            cellStyle: const pw.TextStyle(fontSize: 10),
            rowDecoration: const pw.BoxDecoration(
                border: pw.Border(bottom: pw.BorderSide(color: _line))),
            cellPadding:
                const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            columnWidths: {
              0: const pw.FlexColumnWidth(2),
              1: const pw.FlexColumnWidth(3),
              2: const pw.FlexColumnWidth(3),
              3: const pw.FlexColumnWidth(3),
            },
          ),
          pw.SizedBox(height: 18),

          // --- Payments ---
          if (order.advanceAmount > 0 || orderPayments.isNotEmpty) ...[
            _sectionTitle('Payments'),
            pw.TableHelper.fromTextArray(
              headers: ['Date', 'Type', 'Method', 'Note', 'Amount'],
              data: [
                if (order.advanceAmount > 0)
                  [
                    Fmt.dayMonthYear
                        .format(order.bookingDate ?? order.createdAt),
                    'Advance (at booking)',
                    '-',
                    '-',
                    Fmt.money(order.advanceAmount),
                  ],
                for (final p in orderPayments)
                  [
                    Fmt.dayMonthYear.format(p.date),
                    p.type == PaymentType.advance ? 'Advance' : 'Balance',
                    p.method,
                    _has(p.note) ? p.note!.trim() : '-',
                    Fmt.money(p.amount),
                  ],
              ],
              border: null,
              headerStyle: const pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: _brand),
              cellStyle: const pw.TextStyle(fontSize: 10),
              rowDecoration: const pw.BoxDecoration(
                  border: pw.Border(bottom: pw.BorderSide(color: _line))),
              cellPadding:
                  const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              cellAlignments: {4: pw.Alignment.centerRight},
              headerAlignments: {4: pw.Alignment.centerRight},
            ),
            pw.SizedBox(height: 18),
          ],

          // --- Totals ---
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Container(
              width: 240,
              padding: const pw.EdgeInsets.all(12),
              decoration: const pw.BoxDecoration(
                color: _tint,
                borderRadius: pw.BorderRadius.all(pw.Radius.circular(6)),
              ),
              child: pw.Column(
                children: [
                  _totalRow('Total', Fmt.money(order.totalAmount)),
                  pw.SizedBox(height: 4),
                  _totalRow('Paid', Fmt.money(paid), color: _success),
                  pw.Divider(color: _line),
                  _totalRow(
                    'Balance',
                    Fmt.money(balance),
                    bold: true,
                    color: balance > 0 ? _danger : _success,
                  ),
                ],
              ),
            ),
          ),

          // --- Notes ---
          if (_has(order.notes)) ...[
            pw.SizedBox(height: 18),
            _sectionTitle('Notes'),
            pw.Text(order.notes!.trim(),
                style: const pw.TextStyle(fontSize: 10)),
          ],

          pw.SizedBox(height: 28),
          pw.Center(
            child: pw.Text(
              balance > 0
                  ? 'Kindly clear the outstanding balance of ${Fmt.money(balance)}. Thank you!'
                  : 'Payment complete. Thank you!',
              style: const pw.TextStyle(fontSize: 10, color: _muted),
            ),
          ),
        ],
      ),
    );
    return doc.save();
  }

  static bool _has(String? s) => s != null && s.trim().isNotEmpty;

  static pw.Widget _muted10(String text) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 2),
        child: pw.Text(text,
            style: const pw.TextStyle(fontSize: 10, color: _muted)),
      );

  static pw.Widget _sectionTitle(String text) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 6),
        child: pw.Text(text,
            style: const pw.TextStyle(
                fontSize: 12, fontWeight: pw.FontWeight.bold, color: _brand)),
      );

  static pw.Widget _totalRow(String label, String value,
          {bool bold = false, PdfColor? color}) =>
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label,
              style: pw.TextStyle(
                  fontSize: 11, fontWeight: bold ? pw.FontWeight.bold : null)),
          pw.Text(value,
              style: pw.TextStyle(
                  fontSize: 11,
                  color: color,
                  fontWeight: bold ? pw.FontWeight.bold : null)),
        ],
      );
}
