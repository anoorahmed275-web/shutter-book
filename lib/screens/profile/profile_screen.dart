import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_section_title.dart';
import '../../widgets/common/studio_logo.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late final TextEditingController _businessName;
  late final TextEditingController _name;
  late final TextEditingController _address;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  final _newPassword = TextEditingController();

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider);
    _businessName = TextEditingController(text: user?.businessName ?? '');
    _name = TextEditingController(text: user?.name ?? '');
    _address = TextEditingController(text: user?.address ?? '');
    _email = TextEditingController(text: user?.email ?? '');
    _phone = TextEditingController(text: user?.phone ?? '');
  }

  @override
  void dispose() {
    _businessName.dispose();
    _name.dispose();
    _address.dispose();
    _email.dispose();
    _phone.dispose();
    _newPassword.dispose();
    super.dispose();
  }

  void _save() {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    if (_email.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email cannot be empty')),
      );
      return;
    }
    // Changing the email requires re-verifying it via an OTP (prototype: 1234).
    if (_email.text.trim() != (user.email)) {
      _showEmailOtpDialog();
      return;
    }
    // Changing the password also requires OTP verification (prototype: 1234).
    if (_newPassword.text.isNotEmpty) {
      _showPasswordOtpDialog();
      return;
    }
    _commit();
  }

  /// Password-change verification dialog. Prototype code is 1234.
  void _showPasswordOtpDialog() {
    final otp = TextEditingController();
    String? error;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialog) => AlertDialog(
          title: const Text('Verify password change'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Enter the 4-digit code to confirm your new password',
                  style: Theme.of(dialogContext).textTheme.bodySmall),
              const SizedBox(height: 4),
              Text('(Prototype mode: the code is 1234)',
                  style: Theme.of(dialogContext)
                      .textTheme
                      .bodySmall
                      ?.copyWith(fontStyle: FontStyle.italic)),
              const SizedBox(height: 12),
              TextField(
                controller: otp,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: InputDecoration(
                  labelText: 'OTP',
                  hintText: '1234',
                  errorText: error,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (otp.text.trim() != '1234') {
                  setDialog(() => error = 'Invalid code');
                  return;
                }
                Navigator.of(dialogContext).pop();
                _commit();
              },
              child: const Text('Verify'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _commit() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    try {
      await ref.read(authRepositoryProvider).updateProfile(
            businessName: _businessName.text.trim(),
            name: _name.text.trim(),
            address: _address.text.trim(),
            email: _email.text.trim(),
            phone: _phone.text.trim(),
            newPassword: _newPassword.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Profile updated')));
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Network error. Try again.')),
        );
      }
    }
  }

  /// Email-change verification dialog. Prototype code is 1234.
  void _showEmailOtpDialog() {
    final otp = TextEditingController();
    String? error;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialog) => AlertDialog(
          title: const Text('Verify your email'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Enter the 4-digit code sent to ${_email.text.trim()}',
                  style: Theme.of(dialogContext).textTheme.bodySmall),
              const SizedBox(height: 4),
              Text('(Prototype mode: the code is 1234)',
                  style: Theme.of(dialogContext)
                      .textTheme
                      .bodySmall
                      ?.copyWith(fontStyle: FontStyle.italic)),
              const SizedBox(height: 12),
              TextField(
                controller: otp,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: InputDecoration(
                  labelText: 'OTP',
                  hintText: '1234',
                  errorText: error,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  await ref.read(authRepositoryProvider).verifyOtp(
                      _email.text.trim(), otp.text.trim(), 'email_change');
                  if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                  _commit();
                } on ApiException catch (e) {
                  setDialog(() => error = e.message);
                } catch (_) {
                  setDialog(() => error = 'Network error. Try again.');
                }
              },
              child: const Text('Verify'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: StudioLogo(
              logoPath: user?.logoPath,
              businessName: _businessName.text.isEmpty
                  ? user?.businessName
                  : _businessName.text,
              size: 84,
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text('Logo uploads arrive in the production version',
                style: Theme.of(context).textTheme.bodySmall),
          ),
          AppSpacing.gapXl,
          const AppSectionTitle('Business'),
          TextField(
              controller: _businessName,
              decoration:
                  const InputDecoration(labelText: 'Business / Studio Name'),
              onChanged: (_) => setState(() {})),
          AppSpacing.gapMd,
          TextField(
              controller: _address,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Address')),
          AppSpacing.gapLg,
          const AppSectionTitle('Account'),
          TextField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Owner Name')),
          AppSpacing.gapMd,
          TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email')),
          AppSpacing.gapMd,
          TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone')),
          AppSpacing.gapMd,
          TextField(
            controller: _newPassword,
            obscureText: true,
            decoration: const InputDecoration(
                labelText: 'New Password (leave blank to keep current)'),
          ),
          AppSpacing.gapXl,
          AppButton(label: 'Save Changes', icon: Icons.check, onPressed: _save),
        ],
      ),
    );
  }
}
