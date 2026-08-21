import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/customer.dart';
import '../../providers/category_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/order_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../utils/format.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_section_title.dart';

/// Opens the New Booking form as a modal bottom sheet, pre-filled with [date].
/// Reused from the centre FAB (today) and from the Calendar (selected date).
Future<void> showNewBookingSheet(BuildContext context, DateTime date) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: NewBookingForm(initialDate: date),
    ),
  );
}

class NewBookingForm extends ConsumerStatefulWidget {
  final DateTime initialDate;
  const NewBookingForm({super.key, required this.initialDate});

  @override
  ConsumerState<NewBookingForm> createState() => _NewBookingFormState();
}

class _NewBookingFormState extends ConsumerState<NewBookingForm> {
  final _formKey = GlobalKey<FormState>();

  Customer? _selectedCustomer;
  final _newCustomerName = TextEditingController();
  final _newCustomerPhone = TextEditingController();
  bool _creatingNewCustomer = false;

  final Set<String> _selectedEventTypes = {};
  late DateTime _eventDate;
  final _venue = TextEditingController();
  final _totalAmount = TextEditingController();
  final _advanceAmount = TextEditingController();
  final _notes = TextEditingController();
  final _documentRef = TextEditingController();
  final List<String> _documents = [];

  @override
  void initState() {
    super.initState();
    _eventDate = widget.initialDate;
  }

  @override
  void dispose() {
    _newCustomerName.dispose();
    _newCustomerPhone.dispose();
    _venue.dispose();
    _totalAmount.dispose();
    _advanceAmount.dispose();
    _notes.dispose();
    _documentRef.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _eventDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (picked != null) setState(() => _eventDate = picked);
  }

  void _addDocumentRef() {
    final v = _documentRef.text.trim();
    if (v.isEmpty) return;
    setState(() {
      _documents.add(v);
      _documentRef.clear();
    });
  }

  void _snack(String msg) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(msg)));

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final existingCount = ref.read(orderProvider).where((o) =>
  o.eventDate.year == _eventDate.year &&
  o.eventDate.month == _eventDate.month &&
  o.eventDate.day == _eventDate.day).length;
  if (existingCount >= 6) {
  _snack('Maximum 6 bookings allowed per day');
  return;
  	}
    if (_selectedEventTypes.isEmpty) {
      _snack('Select at least one event type');
      return;
    }

    final total = double.tryParse(_totalAmount.text.trim()) ?? 0;
    final advance = double.tryParse(_advanceAmount.text.trim()) ?? 0;
    if (advance > total) {
      _snack('Advance cannot exceed the total amount');
      return;
    }

    Customer? customer = _selectedCustomer;
    if (_creatingNewCustomer) {
      if (_newCustomerName.text.trim().isEmpty) {
        _snack('Enter a name for the new customer');
        return;
      }
      customer = ref.read(customerProvider.notifier).add(
            name: _newCustomerName.text.trim(),
            phone: _newCustomerPhone.text.trim(),
          );
    }

    if (customer == null) {
      _snack('Select or create a customer');
      return;
    }

    ref.read(orderProvider.notifier).add(
          customerId: customer.id,
          eventTypes: _selectedEventTypes.toList(),
          eventDate: _eventDate,
          venue: _venue.text.trim().isEmpty ? null : _venue.text.trim(),
          totalAmount: total,
          advanceAmount: advance,
          notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
          documents: _documents.isEmpty ? null : List.of(_documents),
        );

    Navigator.of(context).pop();
    _snack('Booking created');
  }

  @override
  Widget build(BuildContext context) {
    final customers = ref.watch(customerProvider);
    final categories = ref.watch(categoryProvider);

    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) => Form(
        key: _formKey,
        child: ListView(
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
            Text('New Booking',
                style: Theme.of(context).textTheme.headlineSmall),
            AppSpacing.gapLg,

            // --- Customer ---
            const AppSectionTitle('Customer'),
            if (!_creatingNewCustomer) ...[
              DropdownButtonFormField<Customer>(
                initialValue: _selectedCustomer,
                isExpanded: true,
                items: customers
                    .map((c) => DropdownMenuItem(
                          value: c,
                          child: Text('${c.name} · ${c.phone}'),
                        ))
                    .toList(),
                onChanged: (c) => setState(() => _selectedCustomer = c),
                decoration:
                    const InputDecoration(labelText: 'Select existing customer'),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                icon: const Icon(Icons.person_add_alt_1, size: 18),
                label: const Text('New Customer'),
                onPressed: () => setState(() {
                  _creatingNewCustomer = true;
                  _selectedCustomer = null;
                }),
              ),
            ] else ...[
              TextFormField(
                controller: _newCustomerName,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _newCustomerPhone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => setState(() => _creatingNewCustomer = false),
                child: const Text('Choose existing customer instead'),
              ),
            ],
            AppSpacing.gapLg,

            // --- Event type multi-select chips (from configurable categories) ---
            const AppSectionTitle('Event Type'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: categories.map((cat) {
                final selected = _selectedEventTypes.contains(cat.name);
                return FilterChip(
                  label: Text(cat.name),
                  selected: selected,
                  selectedColor: cat.color.withValues(alpha: 0.25),
                  checkmarkColor: cat.color,
                  side: BorderSide(
                      color: selected ? cat.color : Theme.of(context).colorScheme.outline),
                  onSelected: (v) => setState(() {
                    v
                        ? _selectedEventTypes.add(cat.name)
                        : _selectedEventTypes.remove(cat.name);
                  }),
                );
              }).toList(),
            ),
            AppSpacing.gapLg,

            // --- Event date ---
            const AppSectionTitle('Event Date'),
            InkWell(
              onTap: _pickDate,
              child: InputDecorator(
                decoration: const InputDecoration(),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today,
                        size: 18, color: AppColors.primary),
                    const SizedBox(width: 10),
                    Text(Fmt.fullDate.format(_eventDate)),
                  ],
                ),
              ),
            ),
            AppSpacing.gapLg,

            TextFormField(
              controller: _venue,
              decoration: const InputDecoration(labelText: 'Venue / Location'),
            ),
            AppSpacing.gapLg,

            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _totalAmount,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration:
                        const InputDecoration(labelText: 'Total Amount (₹)'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Required'
                        : (double.tryParse(v.trim()) == null
                            ? 'Invalid amount'
                            : null),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _advanceAmount,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration:
                        const InputDecoration(labelText: 'Advance Amount (₹)'),
                  ),
                ),
              ],
            ),
            AppSpacing.gapLg,

            TextFormField(
              controller: _notes,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Notes'),
            ),
            AppSpacing.gapLg,

            const AppSectionTitle('Documents / Reference'),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _documentRef,
                    decoration: const InputDecoration(
                        labelText: 'Document name / reference number'),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.add_circle, color: AppColors.primary),
                  onPressed: _addDocumentRef,
                ),
              ],
            ),
            if (_documents.isNotEmpty)
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _documents
                    .map((d) => Chip(
                          label: Text(d),
                          onDeleted: () =>
                              setState(() => _documents.remove(d)),
                        ))
                    .toList(),
              ),
            const SizedBox(height: 28),

            AppButton(label: 'Save Booking', icon: Icons.check, onPressed: _submit),
          ],
        ),
      ),
    );
  }
}
