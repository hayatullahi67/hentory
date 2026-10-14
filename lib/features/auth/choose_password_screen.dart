import 'package:flutter/material.dart';
import '../../core/services/account_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import 'auth_flow.dart';
import 'forgot_password_screen.dart';

/// For an account an admin created (or whose password an admin reset): the
/// user must replace that password with their own before doing anything else.
class ChoosePasswordScreen extends StatefulWidget {
  const ChoosePasswordScreen({super.key});

  @override
  State<ChoosePasswordScreen> createState() => _ChoosePasswordScreenState();
}

class _ChoosePasswordScreenState extends State<ChoosePasswordScreen> {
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
      showSuccessSnack(context, 'Your new password is set.');
      continueAfterSignIn(context);
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = AccountService.instance.user?.fullName.split(' ').first ?? '';
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(title: const Text('Choose Your Password'), automaticallyImplyLeading: false),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.password_rounded, color: AppColors.brandRed, size: 56),
                  const SizedBox(height: 16),
                  Text(
                    name.isEmpty ? 'Welcome to PassPoint' : 'Welcome, $name',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Your admin set a temporary password for you. Choose your own password to continue. '
                    'Nobody else will know it.',
                    style: TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.4),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 28),
                  AppTextField(
                    labelText: 'Temporary Password',
                    hintText: 'The one your admin gave you',
                    controller: _currentController,
                    isPassword: true,
                    prefixIcon: Icons.key_rounded,
                    validator: (v) => v == null || v.isEmpty ? 'Enter the password you signed in with' : null,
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
                      if (v == _currentController.text) return 'Choose a password different from the temporary one';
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
                  AppButton(text: 'Save and Continue', isLoading: _isLoading, onPressed: _save),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => signOut(context),
                    child: const Text('Sign out', style: TextStyle(color: AppColors.textSecondary)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
