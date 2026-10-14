import 'package:flutter/material.dart';
import '../../core/constants/enums.dart';
import '../../core/models/account_models.dart';
import '../../core/services/account_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import 'auth_flow.dart';
import 'auth_routes.dart';

/// Shown when the user's only account cannot be opened yet: waiting for the
/// admin (or PassPoint) to approve it, or rejected or suspended.
class PendingApprovalScreen extends StatefulWidget {
  final Membership membership;

  const PendingApprovalScreen({super.key, required this.membership});

  @override
  State<PendingApprovalScreen> createState() => _PendingApprovalScreenState();
}

class _PendingApprovalScreenState extends State<PendingApprovalScreen> {
  bool _isChecking = false;

  Future<void> _checkAgain() async {
    setState(() => _isChecking = true);
    try {
      await AccountService.instance.refreshProfile();
      if (!mounted) return;
      final now = AccountService.instance.memberships.where((m) => m.id == widget.membership.id).firstOrNull;
      if (now != null && now.canEnter) {
        // Approved: open it straight away.
        await AccountService.instance.selectMembership(now.id);
        if (mounted) continueAfterSignIn(context);
      } else if (now != null && now.status != widget.membership.status) {
        continueAfterSignIn(context);
      } else {
        showSuccessSnack(context, 'Still waiting. We will let you in as soon as you are approved.');
      }
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final membership = widget.membership;
    final isWaiting = membership.status == 'pending' || membership.organization.status == 'pending';
    final color = isWaiting ? AppColors.pending : AppColors.error;
    final title = isWaiting
        ? 'Waiting for Approval'
        : membership.status == 'rejected'
            ? 'Registration Not Approved'
            : 'Account Unavailable';
    final explanation = isWaiting
        ? (membership.role == UserRole.estateAdmin ||
                membership.role == UserRole.schoolAdmin ||
                membership.role == UserRole.eventOrganizer)
            ? 'PassPoint is reviewing ${membership.organization.name}. You will be able to sign in as soon as it is activated.'
            : 'Your ${membership.organization.type.title.toLowerCase()} admin needs to confirm your registration. '
                'You will be able to sign in as soon as they approve you.'
        : membership.blockedReason ?? 'This account cannot be opened right now.';

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 32),
              Center(
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                    border: Border.all(color: color, width: 2),
                  ),
                  child: Icon(isWaiting ? Icons.hourglass_top_rounded : Icons.block_rounded, color: color, size: 46),
                ),
              ),
              const SizedBox(height: 28),
              Text(
                title,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                explanation,
                style: const TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.5),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    _row('Organisation', membership.organization.name),
                    _row('Role', membership.roleLabel),
                    if (membership.detail != null) _row('Details', membership.detail!),
                    _row('Status', isWaiting ? 'Pending' : _capitalize(membership.status != 'active' ? membership.status : membership.organization.status)),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              if (isWaiting) AppButton(text: 'Check Again', isLoading: _isChecking, onPressed: _checkAgain),
              const SizedBox(height: 12),
              AppButton(
                text: 'Join Another Organisation',
                isSecondary: true,
                onPressed: () => Navigator.pushNamed(context, AuthRoutes.register),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => signOut(context),
                child: const Text('Sign out', style: TextStyle(color: AppColors.textSecondary)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 110, child: Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13))),
          Expanded(
            child: Text(value, style: const TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  static String _capitalize(String value) => value.isEmpty ? value : value[0].toUpperCase() + value.substring(1);
}
