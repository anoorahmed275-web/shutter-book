import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/customer.dart';
import '../../models/order.dart';
import '../../providers/category_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/payment_provider.dart';
import '../../theme/app_colors.dart';
import '../../utils/contact_launcher.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_search_bar.dart';
import '../../widgets/common/whatsapp_icon.dart';
import 'customer_detail_screen.dart';

class CustomersScreen extends ConsumerStatefulWidget {
  /// When true (legacy tap-through), only customers with an outstanding
  /// balance are shown and the screen shows its own AppBar.
  final bool onlyWithBalance;

  const CustomersScreen({super.key, this.onlyWithBalance = false});

  @override
  ConsumerState<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends ConsumerState<CustomersScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final customers = ref.watch(customerProvider);
    final orders = ref.watch(orderProvider);
    final payments = ref.watch(paymentProvider);
    ref.watch(categoryProvider);

    double paidFor(Order o) =>
        o.advanceAmount +
        payments
            .where((p) => p.orderId == o.id)
            .fold(0.0, (s, p) => s + p.amount);

    final q = _query.trim().toLowerCase();
    var visible = customers.where((c) {
      if (q.isNotEmpty &&
          !c.name.toLowerCase().contains(q) &&
          !c.phone.toLowerCase().contains(q)) {
        return false;
      }
      if (widget.onlyWithBalance) {
        final custOrders = orders.where((o) => o.customerId == c.id);
        final bal =
            custOrders.fold(0.0, (s, o) => s + (o.totalAmount - paidFor(o)));
        if (bal <= 0) return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    final content = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!widget.onlyWithBalance) ...[
                Text('Customers',
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 8),
              ],
              AppSearchBar(onChanged: (v) => setState(() => _query = v)),
            ],
          ),
        ),
        Expanded(
          child: visible.isEmpty
              ? AppEmptyState(
                  icon: Icons.people_outline,
                  title: customers.isEmpty
                      ? 'No customers yet'
                      : 'No matching customers',
                  message: customers.isEmpty
                      ? 'Customers are added when you create a booking with +.'
                      : 'Try a different search.',
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                  itemCount: visible.length,
                  itemBuilder: (context, i) {
                    final customer = visible[i];
                    return _CustomerCard(
                      customer: customer,
                      onOpen: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              CustomerDetailScreen(customerId: customer.id),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );

    if (!widget.onlyWithBalance) return SafeArea(child: content);
    return Scaffold(
      appBar: AppBar(title: const Text('Pending Payments')),
      body: content,
    );
  }
}

/// WhatsApp brand green — used only for the share-to-WhatsApp action.
const _whatsappGreen = Color(0xFF25D366);

/// A customer list card: avatar, name, phone and Call / WhatsApp actions.
/// Tapping the card opens the shared customer detail. Mirrors the HTML
/// `customerCard`.
class _CustomerCard extends StatelessWidget {
  final Customer customer;
  final VoidCallback onOpen;

  const _CustomerCard({required this.customer, required this.onOpen});

  String get _initials {
    final n = customer.name.trim();
    return n.isEmpty ? '?' : n[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outline),
        boxShadow: theme.brightness == Brightness.light
            ? [
                BoxShadow(
                  color: AppColors.primaryDark.withValues(alpha: 0.05),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ]
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.tintOf(context),
                child: Text(_initials,
                    style: const TextStyle(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(customer.name,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    if (customer.phone.isNotEmpty)
                      Text(customer.phone, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              // Call action — opens the dialer directly. Styled as a rounded
              // tile (light-purple background, purple phone icon) to match the
              // WhatsApp button beside it.
              Tooltip(
                message: 'Call',
                child: Material(
                  color: AppColors.tintOf(context),
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => launchCall(context, customer.phone),
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(Icons.phone_outlined,
                          size: 20, color: AppColors.primary),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // WhatsApp action — opens the chat directly.
              Material(
                color: _whatsappGreen,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => launchWhatsApp(context, customer.phone),
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: WhatsAppIcon(size: 20),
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
