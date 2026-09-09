import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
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
  final _otp = TextEditingController();
  bool _obscure = true;

  /// Two-step flow: false = details form, true = email OTP verification.
  bool _otpStage = false;
  bool _busy = false;
  String? _otpError;

  @override
  void dispose() {
    _businessName.dispose();
    _name.dispose();
    _address.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _confirm.dispose();
    _otp.dispose();
    super.dispose();
  }

  /// Validates the details form, creates the account on the backend (which
  /// seeds categories and emails an OTP), then moves to the OTP step.
  Future<void> _submit() async {
    if (_busy) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final repo = ref.read(authRepositoryProvider);
    try {
      await repo.register(
        name: _name.text.trim().isEmpty
            ? _businessName.text.trim()
            : _name.text.trim(),
        email: _email.text.trim(),
        phone: _phone.text.trim(),
        password: _password.text,
        businessName: _businessName.text.trim(),
        address: _address.text.trim().isEmpty ? null : _address.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _otpError = null;
        _otp.clear();
        _otpStage = true;
      });
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Network error. Is the server running?')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Verifies the email OTP against the backend (DEBUG accepts 1234).
  Future<void> _verifyOtp() async {
    if (_busy) return;
    setState(() => _busy = true);
    final repo = ref.read(authRepositoryProvider);
    try {
      await repo.verifyOtp(_email.text.trim(), _otp.text.trim(), 'register');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email verified — please log in')),
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _otpError = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _otpError = 'Network error. Try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Register')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: _otpStage ? _buildOtpStage(context) : _buildForm(context),
        ),
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    return Form(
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
          _field(_email, 'Email', keyboardType: TextInputType.emailAddress),
          AppSpacing.gapMd,
          _field(_phone, 'Phone', keyboardType: TextInputType.phone),
          AppSpacing.gapMd,
          _field(_password, 'Password', obscure: true),
          AppSpacing.gapMd,
          _field(_confirm, 'Confirm Password', obscure: true, validator: (v) {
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
    );
  }

  /// Email-verification step. Prototype code is 1234.
  Widget _buildOtpStage(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      children: [
        const SizedBox(height: 8),
        Text('Verify your email', style: theme.textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text.rich(
          TextSpan(
            style: theme.textTheme.bodySmall,
            children: [
              const TextSpan(text: 'Enter the 4-digit code sent to '),
              TextSpan(
                  text: _email.text.trim(),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text('(Prototype mode: the code is 1234)',
            style: theme.textTheme.bodySmall
                ?.copyWith(fontStyle: FontStyle.italic)),
        AppSpacing.gapLg,
        TextField(
          controller: _otp,
          keyboardType: TextInputType.number,
          maxLength: 4,
          decoration: const InputDecoration(labelText: 'OTP', hintText: '1234'),
        ),
        if (_otpError != null) ...[
          const SizedBox(height: 8),
          Text(_otpError!, style: const TextStyle(color: Colors.red)),
        ],
        AppSpacing.gapMd,
        AppButton(label: 'Verify & Create Account', onPressed: _verifyOtp),
        AppSpacing.gapMd,
        TextButton(
          onPressed: () => setState(() => _otpStage = false),
          child: const Text('Back'),
        ),
      ],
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
