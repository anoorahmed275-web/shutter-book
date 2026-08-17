import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../controllers/customer_controllers.dart';
import '../../controllers/database_providers.dart';
import '../../domain/models/customer.dart';
import '../../domain/models/event_types.dart';
import '../../domain/models/money.dart';
import '../../theme/app_colors.dart';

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

  /// Parses a decimal-rupee text field into paise without ever holding a
  /// `double` in the domain/data layers — the transient `double` here is
  /// purely for parsing user-typed decimal input, same as the old
  /// `double.tryParse` did, just feeding a [Money] instead of a raw double.
  Money _parseMoney(String text) {
    final rupees = double.tryParse(text.trim()) ?? 0;
    return Money((rupees * 100).round());
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedEventTypes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least one event type')),
      );
      return;
    }

    final eventTypes = _selectedEventTypes.toList();
    final venue = _venue.text.trim().isEmpty ? null : _venue.text.trim();
    final totalAmount = _parseMoney(_totalAmount.text);
    final advanceAmount = _parseMoney(_advanceAmount.text);
    final notes = _notes.text.trim().isEmpty ? null : _notes.text.trim();
    final documents = List<String>.of(_documents);

    if (_creatingNewCustomer) {
      if (_newCustomerName.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter a name for the new customer')),
        );
        return;
      }
      // Customer + order (+ advance payment, if any) in ONE atomic
      // transaction — replaces the old non-atomic two-step write
      // (customerProvider.notifier.add then orderProvider.notifier.add).
      await ref.read(orderRepositoryProvider).createWithNewCustomer(
            customerName: _newCustomerName.text.trim(),
            customerPhone: _newCustomerPhone.text.trim(),
            eventTypes: eventTypes,
            eventDate: _eventDate,
            venue: venue,
            totalAmount: totalAmount,
            advanceAmount: advanceAmount,
            notes: notes,
            documents: documents,
          );
    } else {
      final customer = _selectedCustomer;
      if (customer == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Select or create a customer')),
        );
        return;
      }
      await ref.read(orderRepositoryProvider).create(
            customerId: customer.id,
            eventTypes: eventTypes,
            eventDate: _eventDate,
            venue: venue,
            totalAmount: totalAmount,
            advanceAmount: advanceAmount,
            notes: notes,
            documents: documents,
          );
    }

    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Booking created')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final customers = ref.watch(customersProvider).valueOrNull ?? const [];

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
                  color: Colors.grey.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text('New Booking', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 20),

            // --- Customer ---
            Text('Customer', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            if (!_creatingNewCustomer) ...[
              DropdownButtonFormField<Customer>(
                value: _selectedCustomer,
                isExpanded: true,
                items: customers
                    .map((c) => DropdownMenuItem(
                          value: c,
                          child: Text('${c.name} · ${c.phone}'),
                        ))
                    .toList(),
                onChanged: (c) => setState(() => _selectedCustomer = c),
                decoration: const InputDecoration(labelText: 'Select existing customer'),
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
            const SizedBox(height: 20),

            // --- Event type multi-select chips ---
            Text('Event Type', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: EventTypes.all.map((t) {
                final selected = _selectedEventTypes.contains(t);
                final color = AppColors.forEventType(t);
                return FilterChip(
                  label: Text(t),
                  selected: selected,
                  selectedColor: color.withValues(alpha: 0.25),
                  checkmarkColor: color,
                  onSelected: (v) => setState(() {
                    v ? _selectedEventTypes.add(t) : _selectedEventTypes.remove(t);
                  }),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // --- Event date ---
            Text('Event Date', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            InkWell(
              onTap: _pickDate,
              child: InputDecorator(
                decoration: const InputDecoration(),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today, size: 18),
                    const SizedBox(width: 10),
                    Text(DateFormat('EEEE, d MMM yyyy').format(_eventDate)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _venue,
              decoration: const InputDecoration(labelText: 'Venue / Location'),
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _totalAmount,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Total Amount (₹)'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'This field is required'
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _advanceAmount,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Advance Amount (₹)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _notes,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Notes'),
            ),
            const SizedBox(height: 16),

            Text('Documents', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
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
                  icon: const Icon(Icons.add_circle, color: AppColors.gold),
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
                          onDeleted: () => setState(() => _documents.remove(d)),
                        ))
                    .toList(),
              ),
            const SizedBox(height: 28),

            ElevatedButton(
              onPressed: _submit,
              child: const SizedBox(
                  width: double.infinity,
                  child: Text('Save', textAlign: TextAlign.center)),
            ),
          ],
        ),
      ),
    );
  }
}
