import 'dart:async';

import 'package:flutter/material.dart';
import '../../core/services/account_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import 'auth_flow.dart';

/// Asks for the 6-digit code that was emailed at sign-up.
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  // The backend refuses a new code within a minute of the last one.
  static const _resendWait = 60;

  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  bool _isVerifying = false;
  bool _isResending = false;
  int _secondsLeft = _resendWait;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeController.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _secondsLeft = _resendWait);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) timer.cancel();
    });
  }

  Future<void> _verify() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isVerifying = true);
    try {
      await AccountService.instance.verifyEmail(_codeController.text);
      if (!mounted) return;
      showSuccessSnack(context, 'Your email address is confirmed.');
      continueAfterSignIn(context);
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
  }

  Future<void> _resend() async {
    setState(() => _isResending = true);
    try {
      final message = await AccountService.instance.resendVerificationCode();
      if (!mounted) return;
      showSuccessSnack(context, message);
      _startCountdown();
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = AccountService.instance.user?.email ?? 'your email';
    return Scaffold(
      appBar: AppBar(title: const Text('Confirm Your Email'), automaticallyImplyLeading: false),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),
                const Icon(Icons.mark_email_unread_rounded, color: AppColors.brandRed, size: 64),
                const SizedBox(height: 20),
                const Text(
                  'Check your inbox',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'We sent a 6-digit code to $email. It works for 15 minutes. Check your spam folder if you cannot see it.',
                  style: const TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.4),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                AppTextField(
                  labelText: 'Confirmation Code',
                  hintText: '6-digit code',
                  controller: _codeController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  prefixIcon: Icons.pin_rounded,
                  validator: (v) => RegExp(r'^\d{6}$').hasMatch(v?.trim() ?? '') ? null : 'Enter the 6-digit code',
                ),
                const SizedBox(height: 24),
                AppButton(text: 'Confirm Email', isLoading: _isVerifying, onPressed: _verify),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: _secondsLeft > 0 || _isResending ? null : _resend,
                  child: Text(
                    _secondsLeft > 0 ? 'Send a new code in ${_secondsLeft}s' : 'Send a new code',
                    style: TextStyle(
                      color: _secondsLeft > 0 ? AppColors.textSecondary : AppColors.brandRed,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => signOut(context),
                  child: const Text('Use a different account', style: TextStyle(color: AppColors.textSecondary)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
