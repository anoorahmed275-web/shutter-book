import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../providers/feedback_provider.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/common/app_button.dart';

/// Reused for both "Help & Support" and "Feedback" — same local-only form.
class FeedbackScreen extends ConsumerStatefulWidget {
  final String title;
  const FeedbackScreen({super.key, required this.title});

  @override
  ConsumerState<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends ConsumerState<FeedbackScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _contact;
  final _subject = TextEditingController();
  final _message = TextEditingController();

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider);
    _name = TextEditingController(text: user?.name ?? '');
    _contact = TextEditingController(text: user?.email ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _contact.dispose();
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    ref.read(feedbackProvider.notifier).submit(
          name: _name.text,
          contact: _contact.text,
          subject: _subject.text,
          message: _message.text,
        );
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Thank you!'),
        content: const Text(
            'Your message has been received. (Stored locally in this prototype.)'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'This field is required' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('We would love to hear from you',
                style: Theme.of(context).textTheme.titleMedium),
            AppSpacing.gapLg,
            TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Name'),
                validator: _required),
            AppSpacing.gapMd,
            TextFormField(
                controller: _contact,
                decoration: const InputDecoration(labelText: 'Email / Phone'),
                validator: _required),
            AppSpacing.gapMd,
            TextFormField(
                controller: _subject,
                decoration: const InputDecoration(labelText: 'Subject'),
                validator: _required),
            AppSpacing.gapMd,
            TextFormField(
                controller: _message,
                maxLines: 5,
                decoration: const InputDecoration(labelText: 'Message'),
                validator: _required),
            AppSpacing.gapXl,
            AppButton(label: 'Submit', icon: Icons.send, onPressed: _submit),
          ],
        ),
      ),
    );
  }
}
