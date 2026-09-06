import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:syncfusion_flutter_calendar/calendar.dart';
import '../../models/order.dart';
import '../../providers/category_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/payment_provider.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../utils/pipeline_status.dart';
import '../../widgets/common/app_status_badge.dart';
import '../../widgets/common/order_card.dart';
import '../orders/order_detail_screen.dart';
import 'new_booking_form.dart';

/// Accent-stripe palette cycled per day-card slot (HTML ORDER_SLOT_COLORS).
const _slotColors = [
  Color(0xFF6C4AB6),
  Color(0xFF8FD9A8),
  Color(0xFFF3A6A6),
  Color(0xFF8FC1F0),
  Color(0xFFC9A27A),
  Color(0xFFC9C9C9),
];

/// The memo marker is always drawn in red; only its shape is configurable.
const Color _markerColor = AppColors.danger;

/// Remote image used for the image-style marker.
const String _markerImageUrl =
    'https://i.pinimg.com/236x/79/39/33/7939339173feefb37c1e26ac95615429.jpg';

/// Available memo-marker shapes shown in the picker.
enum MarkerShape { circle, square, squareBox, circleFull, image }

const List<(MarkerShape, String)> _markerShapes = [
  (MarkerShape.circle, 'Circle'),
  (MarkerShape.square, 'Square'),
  (MarkerShape.squareBox, 'Square box'),
  (MarkerShape.circleFull, 'Circle full'),
  (MarkerShape.image, 'Image'),
];

/// Builds the memo marker for a given [shape] at [size], optionally wrapping a
/// [child] (e.g. the day number). Shared by the month cells and the picker.
Widget buildMarker(MarkerShape shape, {double size = 32, Widget? child}) {
  switch (shape) {
    case MarkerShape.circle:
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: _markerColor, width: 2),
        ),
        child: child,
      );
    case MarkerShape.circleFull:
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: _markerColor,
        ),
        child: child,
      );
    case MarkerShape.square:
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _markerColor,
          borderRadius: BorderRadius.circular(6),
        ),
        child: child,
      );
    case MarkerShape.squareBox:
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: _markerColor, width: 2),
        ),
        child: child,
      );
    case MarkerShape.image:
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          image: DecorationImage(
            image: NetworkImage(_markerImageUrl),
            fit: BoxFit.cover,
          ),
        ),
        child: child,
      );
  }
}

/// Whether a shape has a solid fill (so the day number should be white).
bool _markerIsFilled(MarkerShape shape) =>
    shape == MarkerShape.square ||
    shape == MarkerShape.circleFull ||
    shape == MarkerShape.image;

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => CalendarScreenState();
}

class _OrderDataSource extends CalendarDataSource {
  final Color Function(String) colorFor;
  _OrderDataSource(List<Order> orders, this.colorFor) {
    appointments = orders;
  }

  Order _order(int index) => appointments![index] as Order;

  @override
  DateTime getStartTime(int index) => _order(index).eventDate;

  @override
  DateTime getEndTime(int index) =>
      _order(index).eventDate.add(const Duration(hours: 1));

  @override
  String getSubject(int index) {
    final o = _order(index);
    return o.eventTypes.isNotEmpty ? o.eventTypes.first : 'Booking';
  }

  @override
  Color getColor(int index) {
    final o = _order(index);
    final type = o.eventTypes.isNotEmpty ? o.eventTypes.first : 'Other';
    return colorFor(type);
  }

  @override
  bool isAllDay(int index) => true;
}

class CalendarScreenState extends ConsumerState<CalendarScreen> {
  late final CalendarController _calendarController;
  DateTime _displayDate = DateTime.now();
  DateTime _selectedDate = DateTime.now();

  /// Selected memo-marker shape. Always drawn in red; defaults to a filled
  /// circle.
  MarkerShape _markerShape = MarkerShape.circleFull;

  /// When on, the list shows every booking in the visible month; when off
  /// (default) it shows only the selected day's bookings.
  bool _showAllMonth = false;

  static const _monthNames = [
    'January', 'February', 'March', 'April', 'May', 'June', //
    'July', 'August', 'September', 'October', 'November', 'December'
  ];

  @override
  void initState() {
    super.initState();
    _calendarController = CalendarController();
    _calendarController.displayDate = DateTime.now();
  }

  /// Kept for external callers (e.g. deep links) — opens New Booking prefilled.
  void openNewBookingForDate(DateTime date) =>
      showNewBookingSheet(context, date);

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void _goToMonth(int year, int month) {
    final target = DateTime(year, month, 1);
    setState(() => _displayDate = target);
    _calendarController.displayDate = target;
  }

  void _showMarkerPicker() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Memo marker'),
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        content: RadioGroup<MarkerShape>(
          groupValue: _markerShape,
          onChanged: (v) {
            if (v != null) setState(() => _markerShape = v);
            Navigator.of(context).pop();
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (shape, label) in _markerShapes)
                RadioListTile<MarkerShape>(
                  value: shape,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Align(
                    alignment: Alignment.centerLeft,
                    child: buildMarker(shape, size: 34),
                  ),
                  secondary: Text(label),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('CANCEL'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(orderProvider);
    ref.watch(customerProvider);
    final payments = ref.watch(paymentProvider);
    final categoryNotifier = ref.watch(categoryProvider.notifier);
    final customerNotifier = ref.watch(customerProvider.notifier);

    String nameFor(String id) => customerNotifier.byId(id)?.name ?? 'Unknown';
    String phoneFor(String id) => customerNotifier.byId(id)?.phone ?? '';
    double paidFor(Order o) =>
        o.advanceAmount +
        payments
            .where((p) => p.orderId == o.id)
            .fold(0.0, (s, p) => s + p.amount);

    // Days that have at least one booking, mapped to the distinct category
    // colours booked that day (capped at 3 dots, matching the cell design).
    final dayColors = <String, List<Color>>{};
    for (final o in orders) {
      final k = '${o.eventDate.year}-${o.eventDate.month}-${o.eventDate.day}';
      final type = o.eventTypes.isNotEmpty ? o.eventTypes.first : 'Other';
      final color = categoryNotifier.colorFor(type);
      final list = dayColors.putIfAbsent(k, () => <Color>[]);
      if (!list.contains(color) && list.length < 3) list.add(color);
    }

    final dayOrders = orders
        .where((o) => _sameDay(o.eventDate, _selectedDate))
        .toList()
      ..sort((a, b) => a.eventDate.compareTo(b.eventDate));

    final monthOrders = orders
        .where((o) =>
            o.eventDate.year == _displayDate.year &&
            o.eventDate.month == _displayDate.month)
        .toList()
      ..sort((a, b) => b.eventDate.compareTo(a.eventDate));

    // The lower section lists every booking in the visible month. The toggle
    // controls whether that list is shown at all.
    final bottomOrders = monthOrders;

    return SafeArea(
      child: Column(
        children: [
          // --- Month header: nav arrows, title, marker picker ---
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => _goToMonth(
                    _displayDate.month == 1
                        ? _displayDate.year - 1
                        : _displayDate.year,
                    _displayDate.month == 1 ? 12 : _displayDate.month - 1,
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      '${_displayDate.month} ${_monthNames[_displayDate.month - 1]} ${_displayDate.year}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 16),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => _goToMonth(
                    _displayDate.month == 12
                        ? _displayDate.year + 1
                        : _displayDate.year,
                    _displayDate.month == 12 ? 1 : _displayDate.month + 1,
                  ),
                ),
              ],
            ),
          ),
          // --- Calendar (swipe changes month via onViewChanged) ---
          SizedBox(
            height: 300,
            child: SfCalendar(
              view: CalendarView.month,
              headerHeight: 0,
              controller: _calendarController,
              dataSource: _OrderDataSource(orders, categoryNotifier.colorFor),
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              todayHighlightColor: AppColors.primary,
              cellBorderColor: Colors.transparent,
              selectionDecoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.14),
                border: Border.all(color: AppColors.primary, width: 1.5),
                borderRadius: BorderRadius.circular(8),
                shape: BoxShape.rectangle,
              ),
              viewHeaderStyle: const ViewHeaderStyle(
                dayTextStyle:
                    TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              monthViewSettings: const MonthViewSettings(
                showAgenda: false,
                dayFormat: 'EEE',
                appointmentDisplayMode: MonthAppointmentDisplayMode.none,
              ),
              monthCellBuilder: (context, details) =>
                  _buildMonthCell(context, details, dayColors),
              onViewChanged: (details) {
                // Keep the header in sync when the user swipes between months.
                final dates = details.visibleDates;
                final mid = dates[dates.length ~/ 2];
                if (mid.year != _displayDate.year ||
                    mid.month != _displayDate.month) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      setState(() => _displayDate = DateTime(mid.year, mid.month));
                    }
                  });
                }
              },
              onTap: (details) {
                if (details.date != null &&
                    (details.targetElement == CalendarElement.calendarCell ||
                        details.targetElement == CalendarElement.appointment)) {
                  setState(() => _selectedDate = details.date!);
                }
              },
            ),
          ),
          const Divider(height: 1),
          // --- Scrollable lower area: selected day + recent orders ---
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        Fmt.fullDate.format(_selectedDate),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Memo marker',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.brush_outlined,
                          color: _markerColor),
                      onPressed: _showMarkerPicker,
                    ),
                  ],
                ),
                if (dayOrders.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text('No bookings on this day.',
                        style: Theme.of(context).textTheme.bodyMedium),
                  )
                else
                  for (int i = 0; i < dayOrders.length; i++)
                    _DayEventCard(
                      order: dayOrders[i],
                      customerName: nameFor(dayOrders[i].customerId),
                      accent: _slotColors[i % _slotColors.length],
                    ),
                const SizedBox(height: 16),
                // --- Monthly orders section, shown only when toggle is on ---
                Row(
                  children: [
                    Expanded(
                      child: Text('Monthly orders',
                          style: Theme.of(context).textTheme.titleMedium),
                    ),
                    Switch(
                      value: _showAllMonth,
                      onChanged: (v) => setState(() => _showAllMonth = v),
                    ),
                  ],
                ),
                if (_showAllMonth) ...[
                  const SizedBox(height: 8),
                  if (bottomOrders.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text('No bookings this month.',
                          style: Theme.of(context).textTheme.bodyMedium),
                    )
                  else
                    for (final o in bottomOrders)
                      OrderCard(
                        order: o,
                        customerName: nameFor(o.customerId),
                        customerPhone: phoneFor(o.customerId),
                        paid: paidFor(o),
                      ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Custom month cell. Today fills the whole cell; the selected day gets a
  /// ring border. Days with bookings show the memo marker around the day number
  /// plus a row of small category-colour dots beneath it.
  Widget _buildMonthCell(BuildContext context, MonthCellDetails details,
      Map<String, List<Color>> dayColors) {
    final date = details.date;
    final key = '${date.year}-${date.month}-${date.day}';
    final colors = dayColors[key] ?? const <Color>[];
    final hasBooking = colors.isNotEmpty;
    final isSelected = _sameDay(date, _selectedDate);
    final isToday = _sameDay(date, DateTime.now());
    final inMonth = date.month == _displayDate.month;
    final theme = Theme.of(context);

    // The day number is white on today's fill or on a solid marker; otherwise
    // it uses the default text colour.
    final Color numText = isToday || (hasBooking && _markerIsFilled(_markerShape))
        ? Colors.white
        : (theme.textTheme.bodyLarge?.color ?? Colors.black);

    final numberText = Text(
      '${date.day}',
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w800,
        color: numText,
      ),
    );

    return Opacity(
      opacity: inMonth ? 1 : 0.35,
      child: Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: isToday ? AppColors.primary : null,
          borderRadius: BorderRadius.circular(10),
          border: isSelected
              ? Border.all(
                  color: isToday ? Colors.white : AppColors.primary, width: 1.5)
              : null,
        ),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            hasBooking
                ? buildMarker(_markerShape, size: 28, child: numberText)
                : SizedBox(
                    width: 28, height: 28, child: Center(child: numberText)),
            // Category dots (rings) beneath a booked day, à la the design spec.
            if (hasBooking)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final c in colors)
                      Container(
                        width: 7,
                        height: 7,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: c, width: 2),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A compact day-card for the calendar's selected-day list and the month
/// bookings sheet. Mirrors the HTML `.day-card`: colored stripe + date + types
/// + customer + venue + status badge. Tapping opens the order detail.
class _DayEventCard extends StatelessWidget {
  final Order order;
  final String customerName;
  final Color accent;

  const _DayEventCard({
    required this.order,
    required this.customerName,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: order.id)),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: theme.colorScheme.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 5, color: accent),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(Fmt.dayMonthYear.format(order.eventDate),
                        style: theme.textTheme.bodySmall?.copyWith(
                            color: accent, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(order.eventTypes.join(', '),
                        style: theme.textTheme.titleMedium),
                    Text(customerName, style: theme.textTheme.bodyMedium),
                    if (order.venue != null && order.venue!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.place_outlined,
                              size: 14,
                              color: theme.colorScheme.onSurfaceVariant),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(order.venue!,
                                style: theme.textTheme.bodySmall,
                                overflow: TextOverflow.ellipsis),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 8),
                    AppStatusBadge(
                      label: order.pipelineStatus.label,
                      color: order.pipelineStatus.color,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }
}
