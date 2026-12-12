import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../services/logo_storage.dart';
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
    setState(() => _sending = true);
    try {
      await _commit();
    } finally {
      if (mounted) setState(() => _sending = false);
    }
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

  /// Picks an image and keeps a copy in app storage as the studio logo.
  Future<void> _pickLogo() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final dest = await LogoStorage.pickAndStore();
      if (dest == null) return;
      final old = ref.read(currentUserProvider)?.logoPath;
      await ref.read(authRepositoryProvider).setLogo(dest);
      if (old != dest) await LogoStorage.delete(old);
      messenger.showSnackBar(const SnackBar(content: Text('Logo updated')));
    } catch (e) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Could not update the logo')));
    }
  }

  /// Removes the studio logo; the initial is shown again.
  Future<void> _removeLogo() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final old = ref.read(currentUserProvider)?.logoPath;
      await ref.read(authRepositoryProvider).setLogo(null);
      await LogoStorage.delete(old);
      messenger.showSnackBar(const SnackBar(content: Text('Logo removed')));
    } catch (_) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Could not remove the logo')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final hasLogo = (user?.logoPath ?? '').isNotEmpty;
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
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton.icon(
                onPressed: _pickLogo,
                icon: const Icon(Icons.photo_camera_outlined, size: 18),
                label: Text(hasLogo ? 'Change Logo' : 'Add Logo'),
              ),
              if (hasLogo)
                TextButton.icon(
                  onPressed: _removeLogo,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Remove'),
                ),
            ],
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
