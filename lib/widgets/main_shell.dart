import 'package:flutter/material.dart';

import '../screens/calendar/calendar_screen.dart';
import '../screens/customers/customers_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/pipeline/pipeline_screen.dart';
import '../theme/app_tokens.dart';
import 'app_header.dart';

/// Holds the 4 bottom-nav tabs. The centered FAB jumps to the Calendar tab
/// and immediately triggers the New Booking form for today's date.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => MainShellState();
}

class MainShellState extends State<MainShell> {
  int _index = 0;
  final _calendarKey = GlobalKey<CalendarScreenState>();

  late final List<Widget> _tabs = [
    const HomeScreen(),
    const PipelineScreen(),
    const CustomersScreen(),
    CalendarScreen(key: _calendarKey),
  ];

  void goToTab(int i) => setState(() => _index = i);

  void _onFabPressed() {
    setState(() => _index = 3);
    // Defer so the Calendar tab is mounted/visible before we open the form.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _calendarKey.currentState?.openNewBookingForDate(DateTime.now());
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppHeader(),
      body: IndexedStack(index: _index, children: _tabs),
      floatingActionButton: FloatingActionButton(
        onPressed: _onFabPressed,
        child: const Icon(Icons.add),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: DecoratedBox(
        // A hairline instead of a Material shadow to separate the bar from
        // the content above it — same border token every card border uses.
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
        ),
        child: BottomAppBar(
          color: Theme.of(context).colorScheme.surface,
          elevation: 0,
          shape: const CircularNotchedRectangle(),
          notchMargin: AppSpacing.sm,
          padding: EdgeInsets.zero,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _navItem(Icons.home_outlined, Icons.home, 'Home', 0),
              _navItem(Icons.view_kanban_outlined, Icons.view_kanban, 'Pipeline', 1),
              const SizedBox(width: AppSpacing.huge), // gap for the notched FAB
              _navItem(Icons.people_outline, Icons.people, 'Customers', 2),
              _navItem(
                  Icons.calendar_month_outlined, Icons.calendar_month, 'Calendar', 3),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(
      IconData outline, IconData filled, String label, int tabIndex) {
    final selected = _index == tabIndex;
    final color = selected
        ? AppColors.brand
        : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5);
    return InkWell(
      onTap: () => setState(() => _index = tabIndex),
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: AnimatedContainer(
        duration: AppDurations.fast,
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md, vertical: AppSpacing.xs),
        decoration: BoxDecoration(
          color: selected ? AppColors.brand.withValues(alpha: 0.12) : null,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(selected ? filled : outline, color: color, size: 22),
            const SizedBox(height: AppSpacing.xs),
            Text(label, style: TextStyle(fontSize: 11, color: color)),
          ],
        ),
      ),
    );
  }
}
