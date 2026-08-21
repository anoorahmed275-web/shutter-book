import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_section_title.dart';
import 'login_screen.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _businessName = TextEditingController();
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _businessName.dispose();
    _name.dispose();
    _address.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final repo = ref.read(authRepositoryProvider);
    if (repo.findByEmail(_email.text) != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('An account with this email already exists')),
      );
      return;
    }
    repo.register(
      name: _name.text.trim().isEmpty
          ? _businessName.text.trim()
          : _name.text.trim(),
      email: _email.text.trim(),
      phone: _phone.text.trim(),
      password: _password.text,
      businessName: _businessName.text.trim(),
      address: _address.text.trim().isEmpty ? null : _address.text.trim(),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Account created — please log in')),
    );
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Register')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Form(
            key: _formKey,
            child: ListView(
              children: [
                const SizedBox(height: 8),
                Text('Set up your studio',
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 4),
                Text('This information appears in your app header.',
                    style: Theme.of(context).textTheme.bodySmall),
                AppSpacing.gapLg,
                const AppSectionTitle('Business details'),
                _field(_businessName, 'Business / Studio Name',
                    keyboardType: TextInputType.text),
                AppSpacing.gapMd,
                _field(_address, 'Address',
                    keyboardType: TextInputType.streetAddress,
                    optional: true,
                    maxLines: 2),
                AppSpacing.gapMd,
                _field(_name, 'Owner Name',
                    keyboardType: TextInputType.name, optional: true),
                AppSpacing.gapLg,
                const AppSectionTitle('Account'),
                _field(_email, 'Email',
                    keyboardType: TextInputType.emailAddress),
                AppSpacing.gapMd,
                _field(_phone, 'Phone', keyboardType: TextInputType.phone),
                AppSpacing.gapMd,
                _field(_password, 'Password', obscure: true),
                AppSpacing.gapMd,
                _field(_confirm, 'Confirm Password', obscure: true,
                    validator: (v) {
                  if (v != _password.text) return 'Passwords do not match';
                  return null;
                }),
                AppSpacing.gapXl,
                AppButton(label: 'Register', onPressed: _submit),
                AppSpacing.gapMd,
                TextButton(
                  onPressed: () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  ),
                  child: const Text('Already have an account? Login'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    TextInputType? keyboardType,
    bool obscure = false,
    bool optional = false,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscure && _obscure,
      maxLines: obscure ? 1 : maxLines,
      decoration: InputDecoration(
        labelText: optional ? '$label (optional)' : label,
        suffixIcon: obscure
            ? IconButton(
                icon: Icon(_obscure
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _obscure = !_obscure),
              )
            : null,
      ),
      validator: validator ??
          (v) => (!optional && (v == null || v.trim().isEmpty))
              ? 'This field is required'
              : null,
    );
  }
}
