import 'package:flutter/material.dart';
import '../../../core/constants/enums.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/list_ui.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/auth_flow.dart';
import '../../auth/forgot_password_screen.dart';
import '../../estate/data/estate_models.dart' show formatMoment;
import '../data/admin_api.dart';
import '../data/admin_models.dart';

/// Shows one user: details, every account they hold, and the super admin's
/// actions on them. Nobody, including the super admin, can see a password:
/// a forgotten one is replaced with a temporary one instead.
/// Returns true when the user was changed.
Future<bool> showUserDetailSheet(BuildContext context, int userId) async {
  final changed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _UserDetailSheet(userId: userId),
  );
  return changed ?? false;
}

class _UserDetailSheet extends StatefulWidget {
  final int userId;

  const _UserDetailSheet({required this.userId});

  @override
  State<_UserDetailSheet> createState() => _UserDetailSheetState();
}

class _UserDetailSheetState extends State<_UserDetailSheet> {
  PlatformUser? _user;
  Object? _error;
  bool _busy = false;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final user = await AdminApi.instance.user(widget.userId);
      if (mounted) {
        setState(() {
          _user = user;
          _error = null;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  Future<void> _setStatus(String status) async {
    final user = _user!;
    final suspending = status == 'suspended';
    final sure = await confirmAction(
      context,
      title: suspending ? 'Suspend ${user.fullName}?' : 'Reactivate ${user.fullName}?',
      message: suspending
          ? 'They are signed out on every device and cannot use any PassPoint account until reactivated.'
          : 'They can sign in again with their accounts.',
      confirmLabel: suspending ? 'Suspend' : 'Reactivate',
      destructive: suspending,
    );
    if (!sure) return;
    setState(() => _busy = true);
    try {
      final updated = await AdminApi.instance.setUserStatus(user.id, status);
      if (!mounted) return;
      _changed = true;
      setState(() => _user = updated);
      showSuccessSnack(context, suspending ? '${user.fullName} was suspended.' : '${user.fullName} was reactivated.');
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    final user = _user!;
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final password = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Password'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Choose a temporary password for ${user.fullName} and tell it to them. '
                'They are signed out everywhere and must choose their own at their next sign-in.',
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: controller,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Temporary password'),
                validator: validateNewPassword,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) Navigator.pop(context, controller.text);
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (password == null) return;
    setState(() => _busy = true);
    try {
      final message = await AdminApi.instance.resetPassword(user.id, password);
      if (!mounted) return;
      _changed = true;
      showSuccessSnack(context, message);
      await _load();
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _changed);
      },
      child: SafeArea(
        child: user == null
            ? Padding(
                padding: const EdgeInsets.all(32),
                child: _error == null
                    ? const Center(heightFactor: 2, child: CircularProgressIndicator(color: AppColors.brandRed))
                    : EmptyState.error(_error!, onRetry: _load),
              )
            : SingleChildScrollView(padding: const EdgeInsets.all(20), child: _buildBody(user)),
      ),
    );
  }

  Widget _buildBody(PlatformUser user) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: AppColors.brandRed.withValues(alpha: 0.15),
              child: Text(user.initials, style: const TextStyle(color: AppColors.brandRed, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.fullName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                  Text(user.isSuperAdmin ? 'Super Admin' : '${user.accounts.length} account${user.accounts.length == 1 ? '' : 's'}',
                      style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                ],
              ),
            ),
            StatusBadge.custom(text: capitalize(user.status), color: statusColor(user.status)),
          ],
        ),
        const SizedBox(height: 16),
        _row(Icons.alternate_email_rounded, '${user.email}${user.emailVerified ? '  ✓ confirmed' : '  (not confirmed)'}'),
        if (user.phone != null) _row(Icons.phone_android_rounded, user.phone!),
        _row(Icons.event_note_rounded, 'Joined ${formatMoment(user.createdAt)}'),
        _row(Icons.login_rounded, user.lastLoginAt == null ? 'Never signed in' : 'Last sign-in ${formatMoment(user.lastLoginAt!)}'),
        if (user.mustChangePassword) _row(Icons.key_rounded, 'Must choose a new password at next sign-in', color: AppColors.pending),
        const SizedBox(height: 16),
        if (user.accounts.isNotEmpty) ...[
          const SectionLabel('ACCOUNTS'),
          for (final account in user.accounts)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Icon(account.organizationType.icon, size: 20, color: AppColors.brandRed),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(account.organizationName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                        Text(account.roleLabel, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                  StatusBadge.custom(text: capitalize(account.status), color: statusColor(account.status)),
                ],
              ),
            ),
          const SizedBox(height: 12),
        ],
        if (user.isSuperAdmin)
          const Text(
            'Super admin accounts cannot be changed from the app.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
            textAlign: TextAlign.center,
          )
        else if (_busy)
          const Center(child: CircularProgressIndicator(color: AppColors.brandRed))
        else ...[
          AppButton(text: 'Reset Password', icon: Icons.lock_reset_rounded, isSecondary: true, onPressed: _resetPassword),
          const SizedBox(height: 10),
          user.status == 'active'
              ? AppButton(text: 'Suspend User', icon: Icons.pause_circle_outline_rounded, isSecondary: true, onPressed: () => _setStatus('suspended'))
              : AppButton(text: 'Reactivate User', icon: Icons.play_circle_outline_rounded, onPressed: () => _setStatus('active')),
        ],
      ],
    );
  }

  Widget _row(IconData icon, String text, {Color color = AppColors.textPrimary}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Icon(icon, size: 17, color: AppColors.textSecondary),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: TextStyle(fontSize: 13.5, color: color))),
          ],
        ),
      );
}
