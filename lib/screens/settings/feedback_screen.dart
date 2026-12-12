import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../providers/feedback_provider.dart';
import '../../services/app_env.dart';
import '../../services/email_service.dart';
import '../../utils/validators.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/common/app_button.dart';

/// Reused for both "Help & Support" and "Feedback" — a single message field,
/// matching the HTML `renderFeedback`.
class FeedbackScreen extends ConsumerStatefulWidget {
  final String title;

  /// When true (Help & Support), phone + email are compulsory and validated.
  final bool requireContact;

  const FeedbackScreen(
      {super.key, required this.title, this.requireContact = false});

  @override
  ConsumerState<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends ConsumerState<FeedbackScreen> {
  final _message = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  String? _error;
  String? _phoneError;
  String? _emailError;

  /// "What's this about?" — the feedback topic, sent as the subject.
  static const _topics = <(String, IconData)>[
    ('Suggestion', Icons.lightbulb_outline),
    ('Problem', Icons.bug_report_outlined),
    ('Other', Icons.chat_bubble_outline),
  ];
  String _topic = 'Suggestion';
  bool _sending = false;


  @override
  void dispose() {
    _message.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_sending) return;
    final message = _message.text.trim();
    final phone = _phone.text.trim();
    final email = _email.text.trim();

    var ok = true;
    setState(() {
      _error = message.isEmpty ? 'Please enter a message' : null;
      if (widget.requireContact) {
        _phoneError = phone.isEmpty
            ? 'Phone is required'
            : (Validators.isPhone(phone) ? null : 'Enter a valid phone number');
        _emailError = email.isEmpty
            ? 'Email is required'
            : (Validators.isEmail(email) ? null : 'Enter a valid email');
      } else {
        _phoneError = null;
        _emailError = null;
      }
      ok = _error == null && _phoneError == null && _emailError == null;
    });
    if (!ok) return;

    // Email the message to the support inbox so it actually reaches the team.
    final user = ref.read(currentUserProvider);
    final replyTo = widget.requireContact ? email : (user?.email ?? '');
    setState(() => _sending = true);
    try {
      await const EmailService().send(
        to: AppEnv.supportEmails,
        subject: '[${widget.title}] $_topic — ${user?.displayBusinessName ?? 'PVG App user'}',
        replyTo: Validators.isEmail(replyTo) ? replyTo : null,
        body: 'Type: ${widget.title}\n'
            'Topic: $_topic\n'
            'Studio: ${user?.displayBusinessName ?? '-'}\n'
            'Account email: ${user?.email ?? '-'}\n'
            'Account phone: ${user?.phone ?? '-'}\n'
            '${widget.requireContact ? 'Contact phone: $phone\nContact email: $email\n' : ''}'
            '\n$message\n',
      );
    } on EmailException catch (e) {
      if (mounted) {
        setState(() => _sending = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
      return;
    }
    if (!mounted) return;
    setState(() => _sending = false);

    ref.read(feedbackProvider.notifier).submit(
          name: '',
          contact: widget.requireContact ? 'Phone: $phone | Email: $email' : '',
          subject: _topic,
          message: message,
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
          if (widget.requireContact) ...[
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'Phone *',
                hintText: 'Your contact number',
                errorText: _phoneError,
              ),
            ),
            AppSpacing.gapMd,
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: 'Email *',
                hintText: 'you@example.com',
                errorText: _emailError,
              ),
            ),
            AppSpacing.gapMd,
          ],
          Text("What's this about?",
              style: Theme.of(context).textTheme.titleSmall),
          AppSpacing.gapSm,
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final (label, icon) in _topics) _topicChip(label, icon),
            ],
          ),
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
          AppButton(
              label: 'Submit',
              icon: Icons.send,
              onPressed: _submit,
              loading: _sending),
        ],
      ),
    );
  }

  /// A selectable pill for the "What's this about?" topic.
  Widget _topicChip(String label, IconData icon) {
    final theme = Theme.of(context);
    final selected = _topic == label;
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () => setState(() => _topic = label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.tintOf(context) : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected ? AppColors.primary : theme.colorScheme.outline,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 18,
                color: selected
                    ? AppColors.primary
                    : theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? AppColors.primary : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
