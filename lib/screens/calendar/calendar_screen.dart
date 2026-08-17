import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:syncfusion_flutter_calendar/calendar.dart';
import '../../controllers/order_controllers.dart';
import '../../controllers/settings_controllers.dart';
import '../../domain/models/order.dart';
import '../../theme/app_colors.dart';
import '../../widgets/async_value_view.dart';
import 'new_booking_form.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => CalendarScreenState();
}

class _OrderDataSource extends CalendarDataSource {
  _OrderDataSource(List<Order> orders) {
    appointments = orders;
  }

  @override
  DateTime getStartTime(int index) => appointments![index].eventDate;

  @override
  DateTime getEndTime(int index) =>
      appointments![index].eventDate.add(const Duration(hours: 1));

  @override
  String getSubject(int index) {
    final order = appointments![index] as Order;
    return order.eventTypes.isNotEmpty ? order.eventTypes.first : 'Booking';
  }

  @override
  Color getColor(int index) {
    final order = appointments![index] as Order;
    final type = order.eventTypes.isNotEmpty ? order.eventTypes.first : 'Other';
    return AppColors.forEventType(type);
  }

  @override
  bool isAllDay(int index) => true;
}

class CalendarScreenState extends ConsumerState<CalendarScreen> {
  late final CalendarController _calendarController;

  @override
  void initState() {
    super.initState();
    _calendarController = CalendarController();
    _calendarController.displayDate = DateTime.now();
  }

  /// Called by the FAB in MainShell — jumps to Calendar tab and opens the
  /// New Booking form pre-filled with [date].
  void openNewBookingForDate(DateTime date) {
    _openBookingForm(date);
  }

  void _openBookingForm(DateTime date) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom),
        child: NewBookingForm(initialDate: date),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(ordersProvider);
    final locale = ref.watch(localeProvider);

    return SafeArea(
      child: AsyncValueView<List<Order>>(
        value: ordersAsync,
        onRetry: () => ref.invalidate(ordersProvider),
        data: (context, orders) => Localizations.override(
          context: context,
          locale: locale,
          child: Builder(
            builder: (localizedContext) => SfCalendar(
              view: CalendarView.month,
              controller: _calendarController,
              dataSource: _OrderDataSource(orders),
              todayHighlightColor: AppColors.gold,
              selectionDecoration: BoxDecoration(
                border: Border.all(color: AppColors.gold, width: 2),
                borderRadius: BorderRadius.circular(4),
                shape: BoxShape.rectangle,
              ),
              headerStyle: const CalendarHeaderStyle(
                textStyle: TextStyle(
                  fontFamily: 'DMSerifDisplay',
                  fontSize: 20,
                ),
              ),
              monthViewSettings: const MonthViewSettings(
                showAgenda: true,
                appointmentDisplayMode: MonthAppointmentDisplayMode.appointment,
                agendaStyle: AgendaStyle(
                  appointmentTextStyle: TextStyle(fontSize: 13),
                ),
              ),
              onTap: (details) {
                if (details.targetElement == CalendarElement.calendarCell ||
                    details.targetElement == CalendarElement.appointment) {
                  final date = details.date ?? DateTime.now();
                  _openBookingForm(date);
                }
              },
            ),
          ),
        ),
      ),
    );
  }
}
