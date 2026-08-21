import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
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
    ref.read(authRepositoryProvider).updateProfile(
          user,
          businessName: _businessName.text.trim(),
          name: _name.text.trim(),
          address: _address.text.trim(),
          email: _email.text.trim(),
          phone: _phone.text.trim(),
          newPassword: _newPassword.text,
        );
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Profile updated')));
    Navigator.of(context).pop();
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
