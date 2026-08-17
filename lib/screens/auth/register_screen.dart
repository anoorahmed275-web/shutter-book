import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../controllers/auth_controllers.dart';
import '../../controllers/database_providers.dart';
import 'login_screen.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final repo = ref.read(userRepositoryProvider);
    if (await repo.findByEmail(_email.text) != null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('An account with this email already exists')),
      );
      return;
    }
    await repo.register(
      name: _name.text.trim(),
      email: _email.text.trim(),
      phone: _phone.text.trim(),
      passwordHash: hashPassword(_password.text),
    );
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Form(
            key: _formKey,
            child: ListView(
              children: [
                const SizedBox(height: 24),
                Text('Create your account',
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 24),
                _field(_name, 'Name', keyboardType: TextInputType.name),
                const SizedBox(height: 14),
                _field(_email, 'Email', keyboardType: TextInputType.emailAddress),
                const SizedBox(height: 14),
                _field(_phone, 'Phone', keyboardType: TextInputType.phone),
                const SizedBox(height: 14),
                _field(_password, 'Password', obscure: true),
                const SizedBox(height: 14),
                _field(_confirm, 'Confirm Password', obscure: true,
                    validator: (v) {
                  if (v != _password.text) return 'Passwords do not match';
                  return null;
                }),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _submit,
                  child: const SizedBox(
                      width: double.infinity,
                      child: Text('Register', textAlign: TextAlign.center)),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  ),
                  child: const Text("Already have an account? Login"),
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
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscure && _obscure,
      decoration: InputDecoration(
        labelText: label,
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
          (v) => (v == null || v.trim().isEmpty)
              ? 'This field is required'
              : null,
    );
  }
}
