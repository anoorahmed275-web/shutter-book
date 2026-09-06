import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/feedback_provider.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/common/app_button.dart';

/// Reused for both "Help & Support" and "Feedback" — a single message field,
/// matching the HTML `renderFeedback`.
class FeedbackScreen extends ConsumerStatefulWidget {
  final String title;
  const FeedbackScreen({super.key, required this.title});

  @override
  ConsumerState<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends ConsumerState<FeedbackScreen> {
  final _message = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  void _submit() {
    if (_message.text.trim().isEmpty) {
      setState(() => _error = 'Please enter a message');
      return;
    }
    ref.read(feedbackProvider.notifier).submit(
          name: '',
          contact: '',
          subject: '',
          message: _message.text.trim(),
        );
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Thank you!'),
        content: const Text(
            "Your message has been received. We'll get back to you soon."),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('We would love to hear from you',
              style: Theme.of(context).textTheme.titleMedium),
          AppSpacing.gapLg,
          TextField(
            controller: _message,
            maxLines: 6,
            decoration: InputDecoration(
              labelText: 'Message',
              hintText: 'Type your message…',
              errorText: _error,
            ),
          ),
          AppSpacing.gapXl,
          AppButton(label: 'Submit', icon: Icons.send, onPressed: _submit),
        ],
      ),
    );
  }
}
