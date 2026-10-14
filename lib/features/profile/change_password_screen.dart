import 'package:flutter/material.dart';
import '../../core/services/account_service.dart';
import '../../core/widgets/widgets.dart';
import '../../core/theme/app_colors.dart';
import '../auth/auth_flow.dart';
import '../auth/forgot_password_screen.dart';

/// Change the password, confirming the current one first. Other phones and
/// computers are signed out; this one stays signed in.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);
    try {
      await AccountService.instance.changePassword(
        currentPassword: _currentController.text,
        newPassword: _newController.text,
      );
      if (!mounted) return;
      showSuccessSnack(context, 'Password changed. Your other devices have been signed out.');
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
      appBar: AppBar(title: const Text('Change Password')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'For your safety, enter your current password first. You will stay signed in here; '
                  'everywhere else you will need the new password.',
                  style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary, height: 1.4),
                ),
                const SizedBox(height: 24),
                AppTextField(
                  labelText: 'Current Password',
                  hintText: 'Your password now',
                  controller: _currentController,
                  isPassword: true,
                  prefixIcon: Icons.key_rounded,
                  validator: (v) => (v ?? '').isEmpty ? 'Enter your current password' : null,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  labelText: 'New Password',
                  hintText: 'At least 8 characters',
                  controller: _newController,
                  isPassword: true,
                  prefixIcon: Icons.lock_outline_rounded,
                  validator: (v) {
                    final problem = validateNewPassword(v);
                    if (problem != null) return problem;
                    if (v == _currentController.text) return 'Choose a password different from the current one';
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                AppTextField(
                  labelText: 'Confirm New Password',
                  hintText: 'Type it again',
                  controller: _confirmController,
                  isPassword: true,
                  textInputAction: TextInputAction.done,
                  prefixIcon: Icons.lock_clock_outlined,
                  validator: (v) => v != _newController.text ? 'Passwords do not match' : null,
                ),
                const SizedBox(height: 24),
                AppButton(text: 'Change Password', isLoading: _isLoading, onPressed: _save),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
