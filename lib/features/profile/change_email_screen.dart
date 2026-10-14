import 'package:flutter/material.dart';
import '../../core/services/account_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../auth/auth_flow.dart';

/// Change the sign-in email in two steps: the new address and the current
/// password, then the 6-digit code sent to the new address. Until the code is
/// typed, nothing changes.
class ChangeEmailScreen extends StatefulWidget {
  const ChangeEmailScreen({super.key});

  @override
  State<ChangeEmailScreen> createState() => _ChangeEmailScreenState();
}

class _ChangeEmailScreenState extends State<ChangeEmailScreen> {
  final _requestFormKey = GlobalKey<FormState>();
  final _confirmFormKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _codeController = TextEditingController();
  bool _codeSent = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _request() async {
    if (!_requestFormKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);
    try {
      final message = await AccountService.instance.requestEmailChange(
        newEmail: _emailController.text,
        currentPassword: _passwordController.text,
      );
      if (!mounted) return;
      showSuccessSnack(context, message);
      setState(() => _codeSent = true);
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _confirm() async {
    if (!_confirmFormKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);
    try {
      final message = await AccountService.instance.confirmEmailChange(_codeController.text);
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
    final current = AccountService.instance.user?.email ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Change Email')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: _codeSent ? _buildConfirm() : _buildRequest(current),
        ),
      ),
    );
  }

  Widget _buildRequest(String current) {
    return Form(
      key: _requestFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'You sign in with $current. Enter the new address and your password; we will send a code to the new address to make sure it is yours.',
            style: const TextStyle(fontSize: 13.5, color: AppColors.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 24),
          AppTextField(
            labelText: 'New Email Address',
            hintText: 'e.g. name@domain.com',
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            prefixIcon: Icons.alternate_email_rounded,
            validator: (v) {
              final email = (v ?? '').trim();
              if (email.isEmpty) return 'Enter the new email address';
              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) return 'Please enter a valid email';
              if (email.toLowerCase() == current.toLowerCase()) return 'That is already your email address';
              return null;
            },
          ),
          const SizedBox(height: 14),
          AppTextField(
            labelText: 'Current Password',
            hintText: 'To confirm it is you',
            controller: _passwordController,
            isPassword: true,
            textInputAction: TextInputAction.done,
            prefixIcon: Icons.key_rounded,
            validator: (v) => (v ?? '').isEmpty ? 'Enter your password' : null,
          ),
          const SizedBox(height: 24),
          AppButton(text: 'Send Code', isLoading: _isLoading, onPressed: _request),
        ],
      ),
    );
  }

  Widget _buildConfirm() {
    return Form(
      key: _confirmFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'We sent a 6-digit code to ${_emailController.text.trim()}. It works for 15 minutes.',
            style: const TextStyle(fontSize: 13.5, color: AppColors.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 24),
          AppTextField(
            labelText: 'Code from the email',
            hintText: '6-digit code',
            controller: _codeController,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            prefixIcon: Icons.pin_rounded,
            validator: (v) => RegExp(r'^\d{6}$').hasMatch(v?.trim() ?? '') ? null : 'Enter the 6-digit code',
          ),
          const SizedBox(height: 24),
          AppButton(text: 'Confirm New Email', isLoading: _isLoading, onPressed: _confirm),
          const SizedBox(height: 12),
          TextButton(
            onPressed: _isLoading ? null : () => setState(() => _codeSent = false),
            child: const Text('Use a different address', style: TextStyle(color: AppColors.textSecondary)),
          ),
        ],
      ),
    );
  }
}
