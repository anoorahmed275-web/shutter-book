import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../controllers/auth_controllers.dart';
import '../../controllers/database_providers.dart';
import '../../domain/models/user.dart';
import '../../widgets/async_value_view.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _newPassword = TextEditingController();

  // currentUserProvider is now a stream (SQLite reads are async), so the
  // form fields can no longer be seeded synchronously in initState — they
  // populate once from the first successful load instead.
  bool _controllersPopulated = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _newPassword.dispose();
    super.dispose();
  }

  void _populateIfNeeded(User user) {
    if (_controllersPopulated) return;
    _controllersPopulated = true;
    _name.text = user.name;
    _email.text = user.email;
    _phone.text = user.phone;
  }

  Future<void> _save(User user) async {
    await ref.read(userRepositoryProvider).updateProfile(
          user.id,
          name: _name.text.trim(),
          email: _email.text.trim(),
          phone: _phone.text.trim(),
          newPasswordHash:
              _newPassword.text.isEmpty ? null : hashPassword(_newPassword.text),
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Profile updated')));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(currentUserProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: AsyncValueView<User?>(
          value: userAsync,
          onRetry: () => ref.invalidate(currentUserProvider),
          data: (context, user) {
            if (user == null) return const SizedBox.shrink();
            _populateIfNeeded(user);
            return ListView(
              children: [
                TextField(
                    controller: _name,
                    decoration: const InputDecoration(labelText: 'Name')),
                const SizedBox(height: 14),
                TextField(
                    controller: _email,
                    decoration: const InputDecoration(labelText: 'Email')),
                const SizedBox(height: 14),
                TextField(
                    controller: _phone,
                    decoration: const InputDecoration(labelText: 'Phone')),
                const SizedBox(height: 14),
                TextField(
                  controller: _newPassword,
                  obscureText: true,
                  decoration: const InputDecoration(
                      labelText: 'New Password (leave blank to keep current)'),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => _save(user),
                  child: const SizedBox(
                      width: double.infinity,
                      child: Text('Save', textAlign: TextAlign.center)),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
