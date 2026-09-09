import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/order.dart';
import '../../models/payment.dart';
import '../../providers/customer_provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/payment_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../utils/format.dart';
import '../../widgets/common/app_status_badge.dart';
import '../orders/order_detail_screen.dart';

const _monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June', //
  'July', 'August', 'September', 'October', 'November', 'December'
];

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late int _month = DateTime.now().month - 1; // 0-based, like the HTML

  /// Rolling window (in months, from today) applied to the top Total
  /// Earning / Total Pending cards. `null` means all-time.
  int? _rangeMonths;

  static const _rangeOptions = <(String, int?)>[
    ('3 Months', 3),
    ('6 Months', 6),
    ('1 Year', 12),
    ('All time', null),
  ];

  double _paidFor(Order o, List<Payment> payments) =>
      o.advanceAmount +
      payments
          .where((p) => p.orderId == o.id)
          .fold(0.0, (s, p) => s + p.amount);

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(orderProvider);
    final payments = ref.watch(paymentProvider);
    ref.watch(customerProvider);
    final customerNotifier = ref.watch(customerProvider.notifier);
    final theme = Theme.of(context);

    final now = DateTime.now();

    // Totals over the selected rolling window (from today). `_rangeMonths ==
    // null` means all-time.
    final rangeStart = _rangeMonths == null
        ? null
        : DateTime(now.year, now.month - _rangeMonths!, now.day);
    final rangeOrders = rangeStart == null
        ? orders
        : orders.where((o) => !o.eventDate.isBefore(rangeStart)).toList();
    final collected =
        rangeOrders.fold(0.0, (s, o) => s + _paidFor(o, payments));
    final outstanding = rangeOrders.fold(
        0.0, (s, o) => s + (o.totalAmount - _paidFor(o, payments)));

    // Selected month's bookings, split by state. _month is 0-based (like the
    // HTML), while DateTime.month is 1-based — hence the +1.
    final monthB = orders
        .where((o) =>
            o.eventDate.month == _month + 1 && o.eventDate.year == now.year)
        .toList();
    final mCompleted = monthB
        .where((o) => o.effectiveStatus == PipelineStatus.delivered)
        .length;
    final mUpcoming =
        monthB.where((o) => o.effectiveStatus == PipelineStatus.booked).length;
    final mProgress =
        monthB.where((o) => o.effectiveStatus == PipelineStatus.ready).length;

    // Selected month's payments.
    final monthReceived = monthB.fold(0.0, (s, o) => s + _paidFor(o, payments));
    final monthBalance =
        monthB.fold(0.0, (s, o) => s + (o.totalAmount - _paidFor(o, payments)));
    final monthTotal = monthReceived + monthBalance;
    final recvPct =
        monthTotal > 0 ? (monthReceived / monthTotal * 100).round() : 0;

    final recent = [...orders]
      ..sort((a, b) => b.eventDate.compareTo(a.eventDate));
    final recentTop = recent.take(5).toList();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Dashboard', style: theme.textTheme.headlineMedium),
          const SizedBox(height: 4),
          Text('Your studio at a glance', style: theme.textTheme.bodySmall),
          const SizedBox(height: 12),

          // --- Time-range filter for the totals below (from today) ---
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _rangeOptions.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final (label, months) = _rangeOptions[i];
                return ChoiceChip(
                  label: Text(label),
                  selected: _rangeMonths == months,
                  // Highlight only — no checkmark (saves space).
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _rangeMonths = months),
                );
              },
            ),
          ),
          const SizedBox(height: 12),

          // --- Total Earning / Total Pending ---
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  label: 'Total Earning',
                  value: Fmt.money(collected),
                  color: AppColors.success,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  label: 'Total Pending',
                  value: Fmt.money(outstanding),
                  color: AppColors.warning,
                ),
              ),
            ],
          ),

          // --- Monthly overview header + month selector ---
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 20, 0, 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Monthly overview', style: theme.textTheme.titleMedium),
                DropdownButton<int>(
                  value: _month,
                  underline: const SizedBox.shrink(),
                  items: [
                    for (int i = 0; i < 12; i++)
                      DropdownMenuItem(value: i, child: Text(_monthNames[i])),
                  ],
                  onChanged: (v) => setState(() => _month = v ?? _month),
                ),
              ],
            ),
          ),

          // --- Bookings card ---
          _DashCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _cardHead(theme, 'Bookings',
                    '${_monthNames[_month]} ${now.year} · ${monthB.length} total'),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _mini(theme, '${monthB.length}', 'Total Bookings',
                        AppColors.primary),
                    _mini(theme, '$mUpcoming', 'Upcoming', AppColors.info),
                    _mini(
                        theme, '$mProgress', 'In Progress', AppColors.warning),
                    _mini(theme, '$mCompleted', 'Completed', AppColors.success),
                  ],
                ),
                const SizedBox(height: 16),
                _bar(
                    theme,
                    'Upcoming',
                    mUpcoming,
                    math.max(mUpcoming, math.max(mProgress, mCompleted)),
                    AppColors.info),
                _bar(
                    theme,
                    'In Progress',
                    mProgress,
                    math.max(mUpcoming, math.max(mProgress, mCompleted)),
                    AppColors.warning),
                _bar(
                    theme,
                    'Completed',
                    mCompleted,
                    math.max(mUpcoming, math.max(mProgress, mCompleted)),
                    AppColors.success),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // --- Payments donut card ---
          _DashCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _cardHead(
                    theme, 'Payments', '${_monthNames[_month]} ${now.year}'),
                const SizedBox(height: 16),
                Row(
                  children: [
                    SizedBox(
                      width: 120,
                      height: 120,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CustomPaint(
                            size: const Size(120, 120),
                            painter: _DonutPainter(
                              received: monthReceived,
                              balance: monthBalance,
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('$recvPct%',
                                  style: theme.textTheme.titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w800)),
                              Text('received',
                                  style: theme.textTheme.bodySmall),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        children: [
                          _legendRow(theme, AppColors.success,
                              'Amount Received', monthReceived),
                          const SizedBox(height: 10),
                          _legendRow(theme, AppColors.warning, 'Balance',
                              monthBalance),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // --- Recent orders ---
          Text('Recent Orders', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          if (recentTop.isEmpty)
            Text('No orders yet.', style: theme.textTheme.bodyMedium)
          else
            for (final o in recentTop)
              _RecentOrderTile(
                order: o,
                customerName:
                    customerNotifier.byId(o.customerId)?.name ?? 'Unknown',
                paid: _paidFor(o, payments),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => OrderDetailScreen(orderId: o.id),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget _cardHead(ThemeData theme, String title, String sub) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
          Text(sub, style: theme.textTheme.bodySmall),
        ],
      );

  Widget _mini(ThemeData theme, String value, String label, Color color) =>
      Expanded(
        child: Column(
          children: [
            Text(value,
                style: theme.textTheme.titleLarge
                    ?.copyWith(color: color, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(label,
                textAlign: TextAlign.center, style: theme.textTheme.labelSmall),
          ],
        ),
      );

  Widget _bar(ThemeData theme, String label, int value, int max, Color color) {
    final pct = max > 0 ? value / max : 0.0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
              width: 84, child: Text(label, style: theme.textTheme.bodySmall)),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 8,
                backgroundColor:
                    theme.colorScheme.outline.withValues(alpha: 0.3),
                valueColor: AlwaysStoppedAnimation(color),
              ),
            ),
          ),
          SizedBox(
            width: 28,
            child: Text('$value',
                textAlign: TextAlign.right,
                style: theme.textTheme.bodySmall
                    ?.copyWith(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _legendRow(ThemeData theme, Color color, String name, double value) =>
      Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(name, style: theme.textTheme.bodySmall)),
          Text(Fmt.money(value),
              style: theme.textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
        ],
      );
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MetricCard(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.bodySmall),
          const SizedBox(height: 6),
          Text(value,
              style: theme.textTheme.titleLarge
                  ?.copyWith(color: color, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _DashCard extends StatelessWidget {
  final Widget child;
  const _DashCard({required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: child,
    );
  }
}

/// Two-segment donut: received (green) vs balance (amber).
class _DonutPainter extends CustomPainter {
  final double received;
  final double balance;

  _DonutPainter({required this.received, required this.balance});

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 18.0;
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = size.width / 2 - stroke / 2;
    final total = received + balance;

    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = const Color(0x22000000);

    if (total <= 0) {
      canvas.drawCircle(center, radius, base);
      return;
    }

    final arcRect = Rect.fromCircle(center: center, radius: radius);
    const start = -math.pi / 2;
    final recvSweep = received / total * 2 * math.pi;

    final recvPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt
      ..color = AppColors.success;
    final balPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt
      ..color = AppColors.warning;

    canvas.drawArc(arcRect, start, recvSweep, false, recvPaint);
    canvas.drawArc(
        arcRect, start + recvSweep, 2 * math.pi - recvSweep, false, balPaint);
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.received != received || old.balance != balance;
}

class _RecentOrderTile extends StatelessWidget {
  final Order order;
  final String customerName;
  final double paid;
  final VoidCallback onTap;

  const _RecentOrderTile({
    required this.order,
    required this.customerName,
    required this.paid,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final balance = order.totalAmount - paid;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        title: Text(customerName,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
            '${order.eventTypes.join(', ')} · ${Fmt.dayMonthYear.format(order.eventDate)}'),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(Fmt.money(order.totalAmount),
                style: const TextStyle(fontWeight: FontWeight.w700)),
            AppStatusBadge(
              label: balance > 0 ? 'Bal ${Fmt.money(balance)}' : 'Paid',
              color: balance > 0 ? AppColors.danger : AppColors.success,
            ),
          ],
        ),
      ),
    );
  }
}
