import 'package:flutter/material.dart';
import '../../core/services/account_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import 'auth_flow.dart';

/// Forgot password in two steps: send a code to the email, then type the code
/// with a new password.
class ForgotPasswordScreen extends StatefulWidget {
  final String initialEmail;

  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailFormKey = GlobalKey<FormState>();
  final _resetFormKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _codeSent = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail.contains('@') ? widget.initialEmail.trim() : '');
  }

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    if (!_emailFormKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);
    try {
      final message = await AccountService.instance.forgotPassword(_emailController.text);
      if (!mounted) return;
      showSuccessSnack(context, message);
      setState(() => _codeSent = true);
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _reset() async {
    if (!_resetFormKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);
    try {
      final message = await AccountService.instance.resetPassword(
        email: _emailController.text,
        code: _codeController.text,
        newPassword: _passwordController.text,
      );
      if (!mounted) return;
      showSuccessSnack(context, message);
      Navigator.pop(context);
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => _codeSent ? setState(() => _codeSent = false) : Navigator.pop(context),
        ),
        title: const Text('Reset Password'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: _codeSent ? _buildResetStep() : _buildEmailStep(),
        ),
      ),
    );
  }

  Widget _buildEmailStep() {
    return Form(
      key: _emailFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Forgot your password?',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 8),
          const Text(
            'Enter the email address of your account. We will send you a 6-digit code to set a new password.',
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 28),
          AppTextField(
            labelText: 'Email Address',
            hintText: 'e.g. name@domain.com',
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            prefixIcon: Icons.alternate_email_rounded,
            validator: _validateEmail,
          ),
          const SizedBox(height: 24),
          AppButton(text: 'Send Code', isLoading: _isLoading, onPressed: _sendCode),
        ],
      ),
    );
  }

  Widget _buildResetStep() {
    return Form(
      key: _resetFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Set a new password',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 8),
          Text(
            'If ${_emailController.text.trim()} has an account, a code is on its way. It works for 15 minutes.',
            style: const TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 28),
          AppTextField(
            labelText: 'Code from the email',
            hintText: '6-digit code',
            controller: _codeController,
            keyboardType: TextInputType.number,
            prefixIcon: Icons.pin_rounded,
            validator: (v) => RegExp(r'^\d{6}$').hasMatch(v?.trim() ?? '') ? null : 'Enter the 6-digit code',
          ),
          const SizedBox(height: 14),
          AppTextField(
            labelText: 'New Password',
            hintText: 'At least 8 characters',
            controller: _passwordController,
            isPassword: true,
            prefixIcon: Icons.lock_outline_rounded,
            validator: validateNewPassword,
          ),
          const SizedBox(height: 14),
          AppTextField(
            labelText: 'Confirm New Password',
            hintText: 'Type it again',
            controller: _confirmController,
            isPassword: true,
            textInputAction: TextInputAction.done,
            prefixIcon: Icons.lock_clock_outlined,
            validator: (v) => v != _passwordController.text ? 'Passwords do not match' : null,
          ),
          const SizedBox(height: 24),
          AppButton(text: 'Set New Password', isLoading: _isLoading, onPressed: _reset),
          const SizedBox(height: 12),
          TextButton(
            onPressed: _isLoading ? null : _sendCode,
            child: const Text('Send the code again', style: TextStyle(color: AppColors.brandRed, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Please enter your email address';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) return 'Please enter a valid email';
    return null;
  }
}

/// The same basic rule the backend applies; it also refuses common and
/// personal passwords, which it explains itself.
String? validateNewPassword(String? value) {
  if (value == null || value.isEmpty) return 'Please choose a password';
  if (value.length < 8) return 'Password must be at least 8 characters';
  return null;
}
