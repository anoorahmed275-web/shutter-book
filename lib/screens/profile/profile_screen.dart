import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_spacing.dart';
import '../../utils/validators.dart';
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

  bool _sending = false;

  void _snack(String text) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(text)));

  Future<void> _save() async {
    final user = ref.read(currentUserProvider);
    if (user == null || _sending) return;
    final error = Validators.email(_email.text) ??
        Validators.phone(_phone.text) ??
        (_newPassword.text.isEmpty
            ? null
            : Validators.password(_newPassword.text));
    if (error != null) {
      _snack(error);
      return;
    }
    final repo = ref.read(authRepositoryProvider);
    setState(() => _sending = true);
    try {
      // Changing the email requires verifying the new address with an OTP.
      if (_email.text.trim().toLowerCase() != user.email.trim().toLowerCase()) {
        await repo.sendEmailChangeOtp(_email.text.trim());
        if (mounted) _showEmailOtpDialog();
        return;
      }
      // Changing the password requires an OTP sent to the current email.
      if (_newPassword.text.isNotEmpty) {
        final sentTo = await repo.sendPasswordChangeOtp();
        if (mounted) _showPasswordOtpDialog(sentTo);
        return;
      }
    } on AuthException catch (e) {
      if (mounted) _snack(e.message);
      return;
    } finally {
      if (mounted) setState(() => _sending = false);
    }
    _commit();
  }

  /// Password-change verification dialog; the code was emailed to [sentTo].
  void _showPasswordOtpDialog(String sentTo) {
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
              Text(
                  'Enter the $kPasswordChangeOtpLength-digit code sent to '
                  '$sentTo to confirm your new password',
                  style: Theme.of(dialogContext).textTheme.bodySmall),
              const SizedBox(height: 12),
              TextField(
                controller: otp,
                keyboardType: TextInputType.number,
                maxLength: kPasswordChangeOtpLength,
                decoration: InputDecoration(
                  labelText: 'OTP',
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
                  await ref
                      .read(authRepositoryProvider)
                      .verifyOtp(sentTo, otp.text.trim(), 'password_change');
                  if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                  _commit();
                } on AuthException catch (e) {
                  setDialog(() => error = e.message);
                } catch (_) {
                  setDialog(() => error = 'Something went wrong. Try again.');
                }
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
    } on AuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Something went wrong. Try again.')),
        );
      }
    }
  }

  /// Email-change verification dialog; the code was emailed to the new address.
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
              Text(
                  'Enter the $kEmailChangeOtpLength-digit code sent to '
                  '${_email.text.trim()}',
                  style: Theme.of(dialogContext).textTheme.bodySmall),
              const SizedBox(height: 12),
              TextField(
                controller: otp,
                keyboardType: TextInputType.number,
                maxLength: kEmailChangeOtpLength,
                decoration: InputDecoration(
                  labelText: 'OTP',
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
                } on AuthException catch (e) {
                  setDialog(() => error = e.message);
                } catch (_) {
                  setDialog(() => error = 'Something went wrong. Try again.');
                }
              },
              child: const Text('Verify'),
            ),
          ],
        ),
      ),
    );
  }

  /// Picks an image and keeps a copy in app storage as the studio logo.
  Future<void> _pickLogo() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final result = await FilePicker.platform
          .pickFiles(type: FileType.image, withData: false);
      final src = result?.files.single.path;
      if (src == null) return;
      final dir = await getApplicationDocumentsDirectory();
      final ext = src.contains('.') ? src.substring(src.lastIndexOf('.')) : '';
      // New name each time so the image cache never shows the old logo.
      final dest =
          '${dir.path}/studio_logo_${DateTime.now().millisecondsSinceEpoch}$ext';
      await File(src).copy(dest);
      final old = ref.read(currentUserProvider)?.logoPath;
      await ref.read(authRepositoryProvider).setLogo(dest);
      if (old != null && old.isNotEmpty && old != dest) {
        final f = File(old);
        if (await f.exists()) await f.delete();
      }
      messenger.showSnackBar(const SnackBar(content: Text('Logo updated')));
    } catch (e) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Could not update the logo')));
    }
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
            child: GestureDetector(
              onTap: _pickLogo,
              child: StudioLogo(
                logoPath: user?.logoPath,
                businessName: _businessName.text.isEmpty
                    ? user?.businessName
                    : _businessName.text,
                size: 84,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: GestureDetector(
              onTap: _pickLogo,
              child: Text(
                  (user?.logoPath ?? '').isEmpty
                      ? 'Tap to upload logo'
                      : 'Tap to change logo',
                  style: Theme.of(context).textTheme.bodySmall),
            ),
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
          AppButton(
              label: 'Save Changes',
              icon: Icons.check,
              onPressed: _save,
              loading: _sending),
        ],
      ),
    );
  }
}
