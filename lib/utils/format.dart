import 'package:intl/intl.dart';

/// Shared formatters so currency/date rendering is identical everywhere and
/// never re-declared per screen.
class Fmt {
  Fmt._();

  static final NumberFormat currency =
      NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

  static final DateFormat dayMonthYear = DateFormat('d MMM yyyy');
  static final DateFormat fullDate = DateFormat('EEEE, d MMM yyyy');
  static final DateFormat dayMonth = DateFormat('d MMM');
  static final DateFormat time = DateFormat('h:mm a');

  static String money(num value) => currency.format(value);
}
