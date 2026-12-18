import 'dart:math' as math;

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
import '../../widgets/common/order_card.dart';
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

/// Per-booking dot series shown under a booked date, cycled by booking index
/// and capped at its length (6) — the max dots per day.
const List<Color> _dayDotColors = [
  Color(0xFF2EAF62), // green
  Color(0xFF6C4AB6), // purple
  Color(0xFFF3A6A6), // light red
  Color(0xFFFFC94D), // yellow
  Color(0xFF00BCD4), // cyan
  Color(0xFFF57C00), // orange
];

/// Default memo-marker colour (red); the colour is now user-configurable.
const Color _defaultMarkerColor = AppColors.danger;

/// Preset colours offered in the marker colour picker (plus a custom option).
const List<Color> _markerColors = [
  _defaultMarkerColor,
  Color(0xFF6C4AB6), // brand purple
  Color(0xFF1565C0), // blue
  Color(0xFF2E7D32), // green
  Color(0xFFF57C00), // orange
  Color(0xFFAD1457), // pink
  Color(0xFF00838F), // teal
  Color(0xFF212121), // near-black
];

/// Available memo-marker shapes shown in the picker.
enum MarkerShape { circle, square, squareBox, circleFull, handCircle }

const List<(MarkerShape, String)> _markerShapes = [
  (MarkerShape.circle, 'Circle'),
  (MarkerShape.square, 'Square'),
  (MarkerShape.squareBox, 'Square box'),
  (MarkerShape.circleFull, 'Circle full'),
  (MarkerShape.handCircle, 'Hand Circle'),
];

/// Builds the memo marker for a given [shape] at [size], optionally wrapping a
/// [child] (e.g. the day number). Shared by the month cells and the picker.
Widget buildMarker(MarkerShape shape,
    {double size = 32, Color color = _defaultMarkerColor, Widget? child}) {
  switch (shape) {
    case MarkerShape.circle:
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 2),
        ),
        child: child,
      );
    case MarkerShape.circleFull:
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
        ),
        child: child,
      );
    case MarkerShape.square:
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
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
          border: Border.all(color: color, width: 2),
        ),
        child: child,
      );
    case MarkerShape.handCircle:
      // Organic, slightly irregular hand-drawn circle looped around the day
      // number, painted in the selected colour.
      return SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _HandCirclePainter(color: color, strokeWidth: size * 0.07),
          child: Center(child: child),
        ),
      );
  }
}

/// Whether a shape has a solid fill (so the day number should be white).
bool _markerIsFilled(MarkerShape shape) =>
    shape == MarkerShape.square || shape == MarkerShape.circleFull;

/// Paints an organic, hand-drawn circle: a slightly wobbly, slightly
/// over-shooting loop so it reads as sketched rather than geometric. The wobble
/// is deterministic (sine-based) so the marker looks stable across rebuilds.
class _HandCirclePainter extends CustomPainter {
  final Color color;
  final double strokeWidth;

  const _HandCirclePainter({required this.color, this.strokeWidth = 2});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    // Slightly elliptical, a touch tilted, so it never looks machine-perfect.
    final rx = size.width * 0.46;
    final ry = size.height * 0.42;
    const steps = 48;
    const start = -0.6; // where the "pen" starts
    const sweep = 2 * math.pi + 0.5; // overshoot so the loop crosses itself

    final path = Path();
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final a = start + sweep * t;
      // Deterministic radial wobble for the hand-drawn feel.
      final wobble =
          1 + 0.05 * math.sin(a * 3 + 0.7) + 0.035 * math.sin(a * 5 + 2.1);
      final x = center.dx + rx * wobble * math.cos(a);
      final y = center.dy + ry * wobble * math.sin(a);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_HandCirclePainter old) =>
      old.color != color || old.strokeWidth != strokeWidth;
}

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

  /// Selected memo-marker shape; defaults to a filled circle.
  MarkerShape _markerShape = MarkerShape.circleFull;

  /// Selected memo-marker colour; defaults to the brand purple (same as the
  /// today's-date highlight).
  Color _markerColor = AppColors.primary;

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
      builder: (_) => DefaultTabController(
        length: 2,
        child: AlertDialog(
          title: const Text('Memo marker'),
          contentPadding: const EdgeInsets.fromLTRB(0, 12, 0, 0),
          content: SizedBox(
            width: 320,
            height: 360,
            child: StatefulBuilder(
              builder: (context, setInner) {
                // Apply a change to both the calendar and the dialog preview.
                void apply(VoidCallback fn) {
                  setState(fn);
                  setInner(() {});
                }

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Live preview of the current shape + colour.
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: buildMarker(
                        _markerShape,
                        size: 46,
                        color: _markerColor,
                        child: Text(
                          '${_selectedDate.day}',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: _markerIsFilled(_markerShape)
                                ? Colors.white
                                : null,
                          ),
                        ),
                      ),
                    ),
                    const TabBar(
                      tabs: [Tab(text: 'Shape'), Tab(text: 'Colour')],
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          _shapeTab(apply),
                          _colorTab(apply),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('DONE'),
            ),
          ],
        ),
      ),
    );
  }

  /// Grid of marker shapes (drawn in the current colour) for the Shape tab.
  Widget _shapeTab(void Function(VoidCallback) apply) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        alignment: WrapAlignment.center,
        children: [
          for (final (shape, label) in _markerShapes)
            _pickerTile(
              selected: _markerShape == shape,
              label: label,
              onTap: () => apply(() => _markerShape = shape),
              child: buildMarker(shape, size: 34, color: _markerColor),
            ),
        ],
      ),
    );
  }

  /// Preset colour swatches plus a custom-colour option for the Colour tab.
  Widget _colorTab(void Function(VoidCallback) apply) {
    final isPreset = _markerColors.contains(_markerColor);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        alignment: WrapAlignment.center,
        children: [
          for (final c in _markerColors)
            _pickerTile(
              selected: _markerColor == c,
              onTap: () => apply(() => _markerColor = c),
              child: _colorDot(c),
            ),
          _pickerTile(
            selected: !isPreset,
            label: 'Custom',
            onTap: () => _showCustomColorDialog(apply),
            child: Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: SweepGradient(colors: [
                  Colors.red,
                  Colors.yellow,
                  Colors.green,
                  Colors.cyan,
                  Colors.blue,
                  Colors.purple,
                  Colors.red,
                ]),
              ),
              child: Icon(
                isPreset ? Icons.colorize : Icons.check,
                size: 18,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _colorDot(Color c) => Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: c,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 2)],
        ),
      );

  /// A tappable tile with a selection ring, used in both picker tabs.
  Widget _pickerTile({
    required bool selected,
    required Widget child,
    required VoidCallback onTap,
    String? label,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 68,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: selected ? AppColors.primary.withValues(alpha: 0.08) : null,
          border: Border.all(
            color: selected ? AppColors.primary : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: 38, child: Center(child: child)),
            if (label != null) ...[
              const SizedBox(height: 6),
              Text(
                label,
                style: const TextStyle(fontSize: 11),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// RGB slider dialog for picking a custom marker colour.
  void _showCustomColorDialog(void Function(VoidCallback) apply) {
    Color temp = _markerColor;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Custom colour'),
        content: StatefulBuilder(
          builder: (context, setSlider) {
            Widget channel(String label, double value, Color tint,
                ValueChanged<double> set) {
              return Row(
                children: [
                  SizedBox(width: 16, child: Text(label)),
                  Expanded(
                    child: Slider(
                      value: value,
                      max: 255,
                      activeColor: tint,
                      onChanged: (v) => setSlider(() => set(v)),
                    ),
                  ),
                  SizedBox(
                    width: 30,
                    child: Text('${value.round()}', textAlign: TextAlign.right),
                  ),
                ],
              );
            }

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: temp,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.black12),
                  ),
                ),
                const SizedBox(height: 8),
                channel('R', temp.r * 255, Colors.red,
                    (v) => temp = temp.withValues(red: v / 255)),
                channel('G', temp.g * 255, Colors.green,
                    (v) => temp = temp.withValues(green: v / 255)),
                channel('B', temp.b * 255, Colors.blue,
                    (v) => temp = temp.withValues(blue: v / 255)),
              ],
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () {
              apply(() => _markerColor = temp);
              Navigator.of(context).pop();
            },
            child: const Text('SELECT'),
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

    // One dot per booking on a date, coloured by the fixed dot series (green,
    // purple, light red, yellow, cyan, orange), capped at 6 dots per day. Each
    // event line counts, so a multi-event booking (or several bookings) on the
    // same date shows one dot per event.
    final dayColors = <String, List<Color>>{};
    for (final o in orders) {
      for (final line in o.eventLines) {
        final d = line.date;
        final k = '${d.year}-${d.month}-${d.day}';
        final list = dayColors.putIfAbsent(k, () => <Color>[]);
        if (list.length < _dayDotColors.length) {
          list.add(_dayDotColors[list.length]);
        }
      }
    }

    // A booking belongs to every date that any of its event lines falls on,
    // so a multi-day booking (e.g. 15th and 16th) shows under each day.
    DateTime? lineOn(Order o, bool Function(DateTime) test) {
      for (final line in o.eventLines) {
        if (test(line.date)) return line.date;
      }
      return null;
    }

    DateTime? onSelectedDay(Order o) =>
        lineOn(o, (d) => _sameDay(d, _selectedDate));
    DateTime? inDisplayMonth(Order o) => lineOn(
        o,
        (d) =>
            d.year == _displayDate.year && d.month == _displayDate.month);

    final dayOrders = orders.where((o) => onSelectedDay(o) != null).toList()
      ..sort((a, b) => onSelectedDay(a)!.compareTo(onSelectedDay(b)!));

    final monthOrders = orders.where((o) => inDisplayMonth(o) != null).toList()
      ..sort((a, b) => inDisplayMonth(b)!.compareTo(inDisplayMonth(a)!));

    // The lower section lists every booking in the visible month. The toggle
    // controls whether that list is shown at all.
    final bottomOrders = monthOrders;

    return SafeArea(
      // The whole screen scrolls top-to-bottom as one: header, calendar and
      // the day/month lists move together instead of the calendar staying
      // pinned above an inner scroll view.
      child: SingleChildScrollView(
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
                        '${_monthNames[_displayDate.month - 1]} ${_displayDate.year}',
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
                // The custom month cell (_buildMonthCell) draws its own
                // selection ring, so disable Syncfusion's built-in selection
                // border here to avoid a doubled border on the selected day.
                selectionDecoration: const BoxDecoration(),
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
                        setState(
                            () => _displayDate = DateTime(mid.year, mid.month));
                      }
                    });
                  }
                },
                onTap: (details) {
                  if (details.date != null &&
                      (details.targetElement == CalendarElement.calendarCell ||
                          details.targetElement ==
                              CalendarElement.appointment)) {
                    setState(() => _selectedDate = details.date!);
                  }
                },
              ),
            ),
            const Divider(height: 1),
            // --- Lower area: selected day + recent orders ---
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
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
                        icon: Icon(Icons.brush_outlined, color: _markerColor),
                        onPressed: _showMarkerPicker,
                      ),
                      Tooltip(
                        message: 'Show all monthly orders',
                        child: Switch(
                          value: _showAllMonth,
                          onChanged: (v) => setState(() => _showAllMonth = v),
                        ),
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
                      OrderCard(
                        order: dayOrders[i],
                        customerName: nameFor(dayOrders[i].customerId),
                        customerPhone: phoneFor(dayOrders[i].customerId),
                        paid: paidFor(dayOrders[i]),
                        accentStripe: _slotColors[i % _slotColors.length],
                      ),
                  const SizedBox(height: 16),
                  // --- Monthly orders section, toggled from the header switch ---
                  Text('Monthly orders',
                      style: Theme.of(context).textTheme.titleMedium),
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
    final Color numText =
        isToday || (hasBooking && _markerIsFilled(_markerShape))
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
                ? buildMarker(_markerShape,
                    size: 28, color: _markerColor, child: numberText)
                : SizedBox(
                    width: 28, height: 28, child: Center(child: numberText)),
            // One ring dot per booking beneath a booked day (max 6), coloured
            // by the fixed dot series. FittedBox keeps them within the cell.
            if (hasBooking)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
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
              ),
          ],
        ),
      ),
    );
  }
}

