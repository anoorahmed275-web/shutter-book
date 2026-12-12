import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_colors.dart';
import '../../utils/validators.dart';
import 'login_screen.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

enum _Step { email, otp, newPassword }

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  _Step _step = _Step.email;
  final _email = TextEditingController();
  final _otp = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _otp.dispose();
    _newPassword.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submitEmail() async {
    if (_busy) return;
    final invalid = Validators.email(_email.text);
    if (invalid != null) {
      setState(() => _error = invalid);
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(authRepositoryProvider).forgotPassword(_email.text.trim());
      if (mounted) {
        setState(() {
          _error = null;
          _otp.clear();
          _step = _Step.otp;
        });
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Something went wrong. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submitOtp() async {
    if (_busy) return;
    if (_otp.text.trim().isEmpty) {
      setState(() => _error = 'Enter the code sent to your email');
      return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(authRepositoryProvider)
          .verifyOtp(_email.text.trim(), _otp.text.trim(), 'reset');
      if (mounted) {
        setState(() {
          _error = null;
          _step = _Step.newPassword;
        });
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Something went wrong. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submitNewPassword() async {
    if (_busy) return;
    final weak = Validators.password(_newPassword.text);
    if (weak != null) {
      setState(() => _error = weak);
      return;
    }
    if (_newPassword.text != _confirm.text) {
      setState(() => _error = 'Passwords do not match');
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(authRepositoryProvider).resetPassword(
            _email.text.trim(),
            _newPassword.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password updated — please log in')),
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Something went wrong. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Forgot Password')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: ListView(
            children: [
              const SizedBox(height: 16),
              if (_step == _Step.email) ..._emailStep(),
              if (_step == _Step.otp) ..._otpStep(),
              if (_step == _Step.newPassword) ..._newPasswordStep(),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: AppColors.danger)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _emailStep() => [
        Text('Enter your account email',
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Email'),
        ),
        const SizedBox(height: 20),
        ElevatedButton(
          onPressed: _submitEmail,
          child: const SizedBox(
              width: double.infinity,
              child: Text('Verify', textAlign: TextAlign.center)),
        ),
      ];

  List<Widget> _otpStep() => [
        Text('Enter OTP', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(
          "Enter the 6-digit code sent to ${_email.text.trim()}",
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _otp,
          keyboardType: TextInputType.number,
          maxLength: kResetOtpLength,
          decoration: const InputDecoration(labelText: 'OTP'),
        ),
        const SizedBox(height: 20),
        ElevatedButton(
          onPressed: _submitOtp,
          child: const SizedBox(
              width: double.infinity,
              child: Text('Verify', textAlign: TextAlign.center)),
        ),
      ];

  List<Widget> _newPasswordStep() => [
        Text('Reset Password', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        TextField(
          controller: _newPassword,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'New Password'),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _confirm,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Confirm Password'),
        ),
        const SizedBox(height: 20),
        ElevatedButton(
          onPressed: _submitNewPassword,
          child: const SizedBox(
              width: double.infinity,
              child: Text('Reset Password', textAlign: TextAlign.center)),
        ),
      ];
}
