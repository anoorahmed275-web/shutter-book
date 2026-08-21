import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:syncfusion_flutter_calendar/calendar.dart';
import '../../models/order.dart';
import '../../providers/category_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/order_provider.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../utils/pipeline_status.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_status_badge.dart';
import 'new_booking_form.dart';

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
  static const _monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December'
];
  DateTime _selectedDate = DateTime.now();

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

void _showMonthPicker() {
  showModalBottomSheet(
    context: context,
    builder: (_) => GridView.count(
      crossAxisCount: 3,
      padding: const EdgeInsets.all(16),
      shrinkWrap: true,
      children: List.generate(12, (i) {
        final m = i + 1;
        return TextButton(
          onPressed: () {
            _goToMonth(_displayDate.year, m);
            Navigator.pop(context);
          },
          child: Text(
    '${_displayDate.month.toString().padLeft(2, '0')} ${_monthNames[_displayDate.month - 1]}'),
    
        );
      }),
    ),
  );
}

void _showYearPicker() {
  final currentYear = DateTime.now().year;
  showModalBottomSheet(
    context: context,
    builder: (_) => ListView(
      padding: const EdgeInsets.all(16),
      shrinkWrap: true,
      children: List.generate(11, (i) {
        final y = currentYear + i;
        return ListTile(
          title: Text('$y'),
          onTap: () {
            _goToMonth(y, _displayDate.month);
            Navigator.pop(context);
          },
        );
      }),
    ),
  );
}

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(orderProvider);
    ref.watch(customerProvider);
    final categoryNotifier = ref.watch(categoryProvider.notifier);
    final customerNotifier = ref.watch(customerProvider.notifier);

    final dayOrders = orders
        .where((o) => _sameDay(o.eventDate, _selectedDate))
        .toList()
      ..sort((a, b) => a.eventDate.compareTo(b.eventDate));

    return SafeArea(
      child: Column(
        children: [
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left),
                      onPressed: () => _goToMonth(
                        _displayDate.month == 1 ? _displayDate.year - 1 : _displayDate.year,
                        _displayDate.month == 1 ? 12 : _displayDate.month - 1,
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: Wrap(
                          spacing: 6,
                          children: [
  Text(
    '${_displayDate.month.toString().padLeft(2, '0')} ${_monthNames[_displayDate.month - 1]} ${_displayDate.year}',
    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
  ),
],
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right),
                      onPressed: () => _goToMonth(
                        _displayDate.month == 12 ? _displayDate.year + 1 : _displayDate.year,
                        _displayDate.month == 12 ? 1 : _displayDate.month + 1,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 320,
                child: SfCalendar(
                  view: CalendarView.month,
                  headerHeight: 0,
                  controller: _calendarController,
                  headerDateFormat: 'MM MMMM yyyy',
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
                  headerStyle: const CalendarHeaderStyle(
                    textAlign: TextAlign.center,
                    textStyle: TextStyle(
                      fontFamily: 'DMSerifDisplay',
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  viewHeaderStyle: const ViewHeaderStyle(
                    dayTextStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  monthViewSettings: const MonthViewSettings(
                    showAgenda: false,
                    dayFormat: 'EEE',
                    appointmentDisplayMode: MonthAppointmentDisplayMode.indicator,
                    monthCellStyle: MonthCellStyle(
                      textStyle: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.black87),
                    ),
                  ),
                  onTap: (details) {
                    if (details.date != null &&
                        (details.targetElement == CalendarElement.calendarCell ||
                            details.targetElement == CalendarElement.appointment)) {
                      setState(() => _selectedDate = details.date!);
                    }
                  },
                ),
              ),
            ],
          ),
          const Divider(height: 1),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          Fmt.fullDate.format(_selectedDate),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () =>
                            showNewBookingSheet(context, _selectedDate),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Book'),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: dayOrders.isEmpty
                      ? const AppEmptyState(
                          icon: Icons.event_available_outlined,
                          title: 'No bookings on this day',
                          message: 'Tap "Book" to add one.',
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                          itemCount: dayOrders.length,
                          itemBuilder: (context, i) {
                            final o = dayOrders[i];
                            return _DayEventCard(
                              order: o,
                              customerName: customerNotifier
                                      .byId(o.customerId)
                                      ?.name ??
                                  'Unknown',
                              colorFor: categoryNotifier.colorFor,
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DayEventCard extends StatelessWidget {
  final Order order;
  final String customerName;
  final Color Function(String) colorFor;

  const _DayEventCard({
    required this.order,
    required this.customerName,
    required this.colorFor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryType =
        order.eventTypes.isNotEmpty ? order.eventTypes.first : 'Booking';
    final accent = colorFor(primaryType);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 5,
              decoration: BoxDecoration(
                color: accent,
                borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(14)),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(Fmt.time.format(order.eventDate),
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: accent, fontWeight: FontWeight.w600)),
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
    );
  }
}
