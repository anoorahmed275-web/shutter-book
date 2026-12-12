import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/settings_provider.dart';
import '../services/reminder_scheduler.dart';
import 'app_header.dart';
import '../screens/home/home_screen.dart';
import '../screens/orders/orders_screen.dart';
import '../screens/customers/customers_screen.dart';
import '../screens/calendar/calendar_screen.dart';
import '../screens/calendar/new_booking_form.dart';

/// Root scaffold holding the 4 bottom-nav tabs in the client's requested order:
/// Calendar | Orders | (+) | Customers | Dashboard.
/// The prominent centre FAB opens New Booking for today's date.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => MainShellState();
}

class MainShellState extends State<MainShell> {
  int _index = 0;

  late final List<Widget> _tabs = const [
    CalendarScreen(),
    OrdersScreen(),
    CustomersScreen(),
    HomeScreen(),
  ];

  @override
  void initState() {
    super.initState();
    // Ask for the Android 13+ notification permission once the user is in
    // (after login or on launch), if reminders are switched on.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ProviderScope.containerOf(context, listen: false)
          .read(notificationsEnabledProvider)) {
        ReminderScheduler.requestPermission();
      }
    });
  }

  void goToTab(int i) => setState(() => _index = i);

  void _onNewBooking() => showNewBookingSheet(context, DateTime.now());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppHeader(),
      body: IndexedStack(index: _index, children: _tabs),
      floatingActionButton: SizedBox(
        // Slightly larger than the default 56 FAB so the (+) reads as the
        // primary action; the notch resizes to match automatically.
        height: 64,
        width: 64,
        child: FloatingActionButton(
          onPressed: _onNewBooking,
          shape: const CircleBorder(),
          tooltip: 'New Booking',
          // Higher elevation for a more prominent drop shadow.
          elevation: 8,
          highlightElevation: 12,
          child: const Icon(Icons.add, size: 34),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 10,
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _navItem(Icons.calendar_month_outlined, Icons.calendar_month,
                'Calendar', 0),
            _navItem(
                Icons.receipt_long_outlined, Icons.receipt_long, 'Orders', 1),
            const SizedBox(width: 56), // gap for the notched FAB
            _navItem(Icons.people_outline, Icons.people, 'Customers', 2),
            _navItem(Icons.dashboard_outlined, Icons.dashboard, 'Dashboard', 3),
          ],
        ),
      ),
    );
  }

  Widget _navItem(
      IconData outline, IconData filled, String label, int tabIndex) {
    final selected = _index == tabIndex;
    final color = selected
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _index = tabIndex),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(selected ? filled : outline, color: color, size: 24),
              const SizedBox(height: 2),
              Text(label,
                  style: TextStyle(
                      fontSize: 11,
                      color: color,
                      fontWeight:
                          selected ? FontWeight.w600 : FontWeight.w400)),
            ],
          ),
        ),
      ),
    );
  }
}
