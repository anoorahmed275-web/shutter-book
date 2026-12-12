import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_spacing.dart';
import '../../utils/validators.dart';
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

  /// Validates the details form, holds the new account, then moves to the
  /// OTP step. The account is saved once the code is verified.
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
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Verifies the emailed OTP and saves the account.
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
    } on AuthException catch (e) {
      if (mounted) setState(() => _otpError = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _otpError = 'Something went wrong. Try again.');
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
          _field(_email, 'Email',
              keyboardType: TextInputType.emailAddress,
              validator: Validators.email),
          AppSpacing.gapMd,
          _field(_phone, 'Phone',
              keyboardType: TextInputType.phone,
              validator: Validators.phone),
          AppSpacing.gapMd,
          _field(_password, 'Password',
              obscure: true, validator: Validators.password),
          AppSpacing.gapMd,
          _field(_confirm, 'Confirm Password', obscure: true, validator: (v) {
            if (v == null || v.isEmpty) return 'This field is required';
            if (v != _password.text) return 'Passwords do not match';
            return null;
          }),
          AppSpacing.gapXl,
          AppButton(label: 'Register', onPressed: _submit, loading: _busy),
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

  /// Email-verification step: the code was emailed by [AuthRepository.register].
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
        AppSpacing.gapLg,
        TextField(
          controller: _otp,
          keyboardType: TextInputType.number,
          maxLength: kRegisterOtpLength,
          decoration: const InputDecoration(labelText: 'OTP'),
        ),
        if (_otpError != null) ...[
          const SizedBox(height: 8),
          Text(_otpError!, style: const TextStyle(color: Colors.red)),
        ],
        AppSpacing.gapMd,
        AppButton(
            label: 'Verify & Create Account',
            onPressed: _verifyOtp,
            loading: _busy),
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
