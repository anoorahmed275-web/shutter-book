import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/category.dart';
import '../../models/customer.dart';
import '../../models/order.dart';
import '../../providers/category_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/payment_provider.dart';
import '../../services/billing_service.dart';
import '../settings/upgrade_pro_screen.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../utils/format.dart';
import '../../utils/validators.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_section_title.dart';
import '../../widgets/common/service_tag.dart';

/// Opens the New/Edit Booking form as a modal bottom sheet. Pass [order] to
/// edit an existing booking; otherwise a new booking is created, pre-filled
/// with [date]. Mirrors the HTML `nbOpenSheet`.
Future<void> showNewBookingSheet(
  BuildContext context,
  DateTime date, {
  Order? order,
}) async {
  // Free plan: [kFreeBookingLimit] bookings. An active Pro plan is unlimited.
  if (order == null) {
    final container = ProviderScope.containerOf(context, listen: false);
    final isPro = container.read(proProvider).isPro;
    final used = container.read(orderProvider.notifier).bookingsCreated;
    if (!isPro && used >= kFreeBookingLimit) {
      await _showLimitReached(context);
      return;
    }
  }
  if (!context.mounted) return;
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: NewBookingForm(initialDate: date, existing: order),
    ),
  );
}

Future<void> _showLimitReached(BuildContext context) => showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Free limit reached'),
        content: const Text(
            'The free plan includes $kFreeBookingLimit bookings. Upgrade to '
            'Pro for unlimited bookings while your plan is active.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Not now'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const UpgradeProScreen()));
            },
            child: const Text('Upgrade to Pro'),
          ),
        ],
      ),
    );

class NewBookingForm extends ConsumerStatefulWidget {
  final DateTime initialDate;
  final Order? existing;

  const NewBookingForm({super.key, required this.initialDate, this.existing});

  @override
  ConsumerState<NewBookingForm> createState() => _NewBookingFormState();
}

/// Mutable draft of a single event while editing the booking.
class _EventDraft {
  DateTime date;
  final Set<String> types;
  final Set<String> services;
  String venue;

  _EventDraft(this.date,
      {Set<String>? types, Set<String>? services, this.venue = ''})
      : types = types ?? {},
        services = services ?? {};
}

class _NewBookingFormState extends ConsumerState<NewBookingForm> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _nameFocus = FocusNode();
  final _phoneFocus = FocusNode();

  final List<_EventDraft> _events = [];
  final _totalAmount = TextEditingController();
  final _advanceAmount = TextEditingController();
  final _notes = TextEditingController();
  String? _error;

  /// True while the number field holds a value we auto-filled from a matched
  /// customer (so we can clear it again if the name stops matching).
  bool _phoneAutoFilled = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _nameFocus.addListener(() => setState(() {}));
    _phoneFocus.addListener(() => setState(() {}));
    final o = widget.existing;
    if (o != null) {
      final c = ref.read(customerProvider.notifier).byId(o.customerId);
      _name.text = c?.name ?? '';
      _phone.text = c?.phone ?? '';
      _totalAmount.text = o.totalAmount == 0 ? '' : _trim(o.totalAmount);
      _advanceAmount.text = o.advanceAmount == 0 ? '' : _trim(o.advanceAmount);
      _notes.text = o.notes ?? '';
      if (o.events != null && o.events!.isNotEmpty) {
        for (final e in o.events!) {
          _events.add(_EventDraft(e.date,
              types: e.types.toSet(),
              services: e.services.toSet(),
              venue: e.venue ?? ''));
        }
      } else {
        _events.add(_EventDraft(o.eventDate,
            types: o.eventTypes.toSet(),
            services: (o.services ?? const []).toSet(),
            venue: o.venue ?? ''));
      }
    } else {
      _events.add(_EventDraft(widget.initialDate));
    }
  }

  static String _trim(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _nameFocus.dispose();
    _phoneFocus.dispose();
    _totalAmount.dispose();
    _advanceAmount.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate(_EventDraft event) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: event.date,
      firstDate: DateTime.now().subtract(const Duration(days: 365 * 2)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (picked != null) setState(() => event.date = picked);
  }

  /// Category multi-select menu for an event (HTML nbTypeMenu).
  void _pickCategories(_EventDraft event, List<Category> categories) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialog) => AlertDialog(
          title: const Text('Event Category'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final cat in categories)
                  CheckboxListTile(
                    dense: true,
                    activeColor: cat.color,
                    value: event.types.contains(cat.name),
                    title: Text(cat.name),
                    onChanged: (v) {
                      setDialog(() => v == true
                          ? event.types.add(cat.name)
                          : event.types.remove(cat.name));
                      setState(() {});
                    },
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _serviceChip(_EventDraft event, String service) => _ServiceChip(
        service: service,
        selected: event.services.contains(service),
        onTap: () => setState(() => event.services.contains(service)
            ? event.services.remove(service)
            : event.services.add(service)),
      );

  void _submit() {
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Customer name is required');
      return;
    }
    if (_phone.text.trim().isEmpty) {
      setState(() => _error = 'Customer number is required');
      return;
    }
    if (!Validators.isPhone(_phone.text)) {
      setState(() => _error = 'Enter a valid customer number');
      return;
    }
    if (_events.any((e) => e.types.isEmpty)) {
      setState(() => _error = 'Select a category for each event');
      return;
    }
    final total = double.tryParse(_totalAmount.text.trim()) ?? 0;
    if (total <= 0) {
      setState(() => _error = 'Total amount is required');
      return;
    }
    final advance = double.tryParse(_advanceAmount.text.trim()) ?? 0;
    if (advance < 0) {
      setState(() => _error = 'Advance cannot be negative');
      return;
    }
    if (advance > total) {
      setState(() => _error = 'Advance cannot exceed the total amount');
      return;
    }
    if (_isEdit) {
      // Payments already recorded on this booking (besides the advance).
      final received = ref
          .read(paymentProvider.notifier)
          .totalForOrder(widget.existing!.id);
      if (advance + received > total) {
        setState(() => _error =
            'Total cannot be less than the amount already paid (${Fmt.money(advance + received)})');
        return;
      }
    }

    final customer = _resolveCustomer(_name.text.trim(), _phone.text.trim());

    final events = _events
        .map((e) => EventItem(
              date: e.date,
              types: e.types.toList(),
              services: e.services.toList(),
              venue: e.venue.isEmpty ? null : e.venue,
            ))
        .toList();
    final aggregateTypes = <String>[];
    final aggregateServices = <String>[];
    for (final e in events) {
      for (final t in e.types) {
        if (!aggregateTypes.contains(t)) aggregateTypes.add(t);
      }
      for (final s in e.services) {
        if (!aggregateServices.contains(s)) aggregateServices.add(s);
      }
    }
    final primary = events.first;

    if (_isEdit) {
      ref.read(orderProvider.notifier).edit(
            widget.existing!,
            customerId: customer.id,
            eventTypes: aggregateTypes,
            eventDate: primary.date,
            venue: primary.venue,
            totalAmount: total,
            advanceAmount: advance,
            notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
            documents: widget.existing!.documents,
            services: aggregateServices.isEmpty ? null : aggregateServices,
            events: events.length > 1 ? events : null,
          );
    } else {
      ref.read(orderProvider.notifier).add(
            customerId: customer.id,
            eventTypes: aggregateTypes,
            eventDate: primary.date,
            venue: primary.venue,
            totalAmount: total,
            advanceAmount: advance,
            notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
            services: aggregateServices.isEmpty ? null : aggregateServices,
            events: events.length > 1 ? events : null,
          );
    }
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(_isEdit ? 'Booking updated' : 'Booking created')),
    );
  }

  /// Finds the customer for this booking by phone number (formatting ignored).
  /// When editing, the booking's own customer is updated in place rather than
  /// a new customer being created; if the number now belongs to another
  /// customer the booking moves to them, and the old record is removed once it
  /// has no bookings left.
  Customer _resolveCustomer(String name, String phone) {
    final customers = ref.read(customerProvider.notifier);
    final original =
        _isEdit ? customers.byId(widget.existing!.customerId) : null;

    final match = customers.findByPhone(phone, exceptId: original?.id);
    if (match != null) {
      if (original != null) {
        final stillUsed = ref
            .read(orderProvider.notifier)
            .forCustomer(original.id)
            .any((o) => o.id != widget.existing!.id);
        if (!stillUsed) customers.remove(original.id);
      }
      return match;
    }
    if (original != null) {
      original
        ..name = name
        ..phone = phone;
      customers.update(original);
      return original;
    }
    return customers.add(name: name, phone: phone);
  }

  @override
  Widget build(BuildContext context) {
    final customers = ref.watch(customerProvider);
    final categories = ref.watch(categoryProvider);

    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) => ListView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppColors.textSecondary.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Text(_isEdit ? 'Edit Booking' : 'New Booking',
              style: Theme.of(context).textTheme.headlineSmall),
          AppSpacing.gapLg,

          // --- Customer: Name + Number typeahead ---
          const AppSectionTitle('Customer'),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _typeaheadField(
                  controller: _name,
                  focus: _nameFocus,
                  label: 'Name *',
                  hint: 'Customer name',
                  customers: customers,
                  matcher: (c, q) => c.name.toLowerCase().contains(q),
                  // Auto-fill the number when the typed name matches an
                  // existing customer exactly.
                  onChanged: (v) => _autoFillPhoneForName(v, customers),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _typeaheadField(
                  controller: _phone,
                  focus: _phoneFocus,
                  label: 'Number *',
                  hint: 'Mobile number',
                  keyboardType: TextInputType.phone,
                  customers: customers,
                  matcher: (c, q) => c.phone.toLowerCase().contains(q),
                  // Typing a number manually means it's no longer auto-derived.
                  onChanged: (_) => _phoneAutoFilled = false,
                ),
              ),
            ],
          ),
          AppSpacing.gapLg,

          // --- Events ---
          const AppSectionTitle('Events'),
          for (int i = 0; i < _events.length; i++)
            _eventRow(i, _events[i], categories),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add another event'),
              onPressed: () =>
                  setState(() => _events.add(_EventDraft(_events.last.date))),
            ),
          ),
          AppSpacing.gapMd,

          // --- Amounts ---
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _totalAmount,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                      labelText: 'Total Amount (₹) *', hintText: '0'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _advanceAmount,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                      labelText: 'Advance Amount (₹)', hintText: '0'),
                ),
              ),
            ],
          ),
          AppSpacing.gapLg,

          TextField(
            controller: _notes,
            maxLines: 3,
            decoration: const InputDecoration(
                labelText: 'Notes', hintText: 'Anything to remember…'),
          ),
          if (_error != null) ...[
            AppSpacing.gapMd,
            Text(_error!, style: const TextStyle(color: AppColors.danger)),
          ],
          const SizedBox(height: 20),
          AppButton(
              label: _isEdit ? 'Update Booking' : 'Save Booking',
              icon: Icons.check,
              onPressed: _submit),
          AppSpacing.gapSm,
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  /// Keeps the number in sync with the typed customer name: when the name
  /// resolves to a single existing customer, their saved number is filled in;
  /// when it no longer matches, a previously auto-filled number is cleared so a
  /// new customer starts blank. A number the user typed themselves is left
  /// untouched.
  void _autoFillPhoneForName(String typedName, List<Customer> customers) {
    final q = typedName.trim().toLowerCase();
    final matches = q.isEmpty
        ? const <Customer>[]
        : customers
            .where((c) =>
                c.name.toLowerCase().contains(q) && c.phone.trim().isNotEmpty)
            .toList();
    if (matches.length == 1) {
      if (_phone.text.trim() != matches.first.phone) {
        _phone.text = matches.first.phone;
      }
      _phoneAutoFilled = true;
    } else if (_phoneAutoFilled) {
      _phone.clear();
      _phoneAutoFilled = false;
    }
  }

  /// A text field with an inline suggestion list of matching customers,
  /// mirroring the HTML combo. Picking a suggestion fills name + number.
  Widget _typeaheadField({
    required TextEditingController controller,
    required FocusNode focus,
    required String label,
    required String hint,
    required List<Customer> customers,
    required bool Function(Customer, String) matcher,
    TextInputType? keyboardType,
    ValueChanged<String>? onChanged,
  }) {
    final q = controller.text.trim().toLowerCase();
    final matches = (focus.hasFocus && q.isNotEmpty)
        ? customers.where((c) => matcher(c, q)).take(5).toList()
        : <Customer>[];
    // Hide the list once it exactly matches the picked customer.
    final exact = matches.length == 1 &&
        (matches.first.name.toLowerCase() == q ||
            matches.first.phone.toLowerCase() == q);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          focusNode: focus,
          keyboardType: keyboardType,
          onChanged: (v) {
            onChanged?.call(v);
            setState(() {});
          },
          decoration: InputDecoration(labelText: label, hintText: hint),
        ),
        if (matches.isNotEmpty && !exact)
          Container(
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Theme.of(context).colorScheme.outline),
            ),
            child: Column(
              children: [
                for (final c in matches)
                  ListTile(
                    dense: true,
                    title: Text(c.name, style: const TextStyle(fontSize: 13)),
                    subtitle: c.phone.isEmpty
                        ? null
                        : Text(c.phone, style: const TextStyle(fontSize: 11)),
                    onTap: () {
                      setState(() {
                        _name.text = c.name;
                        _phone.text = c.phone;
                        _phoneAutoFilled = true;
                      });
                      FocusScope.of(context).unfocus();
                    },
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _eventRow(int i, _EventDraft event, List<Category> categories) {
    final theme = Theme.of(context);
    final typeLabel = event.types.isEmpty
        ? 'Select type'
        : event.types.length == 1
            ? event.types.first
            : '${event.types.first} +${event.types.length - 1}';

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Event Date + Event Category share a single row.
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Event Date *', style: theme.textTheme.bodySmall),
                    const SizedBox(height: 4),
                    InkWell(
                      onTap: () => _pickDate(event),
                      child: InputDecorator(
                        decoration: const InputDecoration(isDense: true),
                        child: Row(
                          children: [
                            const Icon(Icons.calendar_today,
                                size: 15, color: AppColors.primary),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(Fmt.dayMonthYear.format(event.date),
                                  overflow: TextOverflow.ellipsis),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Event Category *', style: theme.textTheme.bodySmall),
                    const SizedBox(height: 4),
                    InkWell(
                      onTap: () => _pickCategories(event, categories),
                      child: InputDecorator(
                        decoration: const InputDecoration(isDense: true),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(typeLabel,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      color: event.types.isEmpty
                                          ? theme.hintColor
                                          : theme.textTheme.bodyLarge?.color)),
                            ),
                            const Icon(Icons.keyboard_arrow_down, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_events.length > 1)
                IconButton(
                  tooltip: 'Remove event',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close,
                      size: 20, color: AppColors.danger),
                  onPressed: () => setState(() => _events.removeAt(i)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text('Services', style: theme.textTheme.bodySmall),
          const SizedBox(height: 6),
          // Services laid out two per line.
          Column(
            children: [
              for (int r = 0; r < kServices.length; r += 2)
                Padding(
                  padding:
                      EdgeInsets.only(bottom: r + 2 < kServices.length ? 8 : 0),
                  child: Row(
                    children: [
                      Expanded(child: _serviceChip(event, kServices[r])),
                      const SizedBox(width: 8),
                      if (r + 1 < kServices.length)
                        Expanded(child: _serviceChip(event, kServices[r + 1]))
                      else
                        const Expanded(child: SizedBox()),
                    ],
                  ),
                ),
            ],
          ),
          if (event.venue.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.place_outlined,
                    size: 14, color: theme.colorScheme.onSurfaceVariant),
                const SizedBox(width: 4),
                Expanded(
                    child: Text(event.venue,
                        style: theme.textTheme.bodySmall,
                        overflow: TextOverflow.ellipsis)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Service selection chip matching the HTML `.svc-chip`: a checkbox that turns
/// green when selected, the service icon, and its label. Selected chips get a
/// primary border + light-purple fill.
class _ServiceChip extends StatelessWidget {
  final String service;
  final bool selected;
  final VoidCallback onTap;

  const _ServiceChip({
    required this.service,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.tintOf(context) : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: selected ? AppColors.primary : theme.colorScheme.outline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Checkbox — green when selected.
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: selected ? AppColors.success : theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                    color: selected
                        ? AppColors.success
                        : theme.colorScheme.outline,
                    width: 1.5),
              ),
              child: selected
                  ? const Icon(Icons.check, size: 12, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 8),
            Icon(serviceIcon(service), size: 18, color: AppColors.primary),
            const SizedBox(width: 6),
            Text(service,
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
