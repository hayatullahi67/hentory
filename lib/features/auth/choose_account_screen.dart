import 'package:flutter/material.dart';
import '../../core/constants/enums.dart';
import '../../core/models/account_models.dart';
import '../../core/services/account_service.dart';
import '../../core/theme/app_colors.dart';
import 'auth_flow.dart';
import 'auth_routes.dart';

/// After sign-in, when the user belongs to more than one organisation or
/// role: lists every account so they can pick which one to open.
class ChooseAccountScreen extends StatefulWidget {
  const ChooseAccountScreen({super.key});

  @override
  State<ChooseAccountScreen> createState() => _ChooseAccountScreenState();
}

class _ChooseAccountScreenState extends State<ChooseAccountScreen> {
  int? _opening;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    // One account that can be opened and nothing else to choose (for example
    // just after confirming the email): open it straight away.
    final accounts = AccountService.instance;
    final only = accounts.memberships.length == 1 ? accounts.memberships.first : null;
    if (only != null && only.canEnter && !(accounts.user?.isSuperAdmin ?? false)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _open(only);
      });
    }
  }

  Future<void> _open(Membership membership) async {
    setState(() => _opening = membership.id);
    try {
      await AccountService.instance.selectMembership(membership.id);
      if (mounted) continueAfterSignIn(context);
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _opening = null);
    }
  }

  Future<void> _refresh() async {
    setState(() => _refreshing = true);
    try {
      await AccountService.instance.refreshProfile();
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accounts = AccountService.instance;
    return AnimatedBuilder(
      animation: accounts,
      builder: (context, _) {
        final user = accounts.user;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Choose Account'),
            automaticallyImplyLeading: false,
            actions: [
              IconButton(
                tooltip: 'Check again',
                icon: _refreshing
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.brandRed))
                    : const Icon(Icons.refresh_rounded),
                onPressed: _refreshing ? null : _refresh,
              ),
            ],
          ),
          body: SafeArea(
            child: RefreshIndicator(
              color: AppColors.brandRed,
              onRefresh: _refresh,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    'Hello${user == null ? '' : ', ${user.fullName.split(' ').first}'}',
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Which account do you want to use?',
                    style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 20),
                  if (user?.isSuperAdmin ?? false) ...[
                    _SuperAdminTile(
                      onTap: () => Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => getDashboardForRole(UserRole.superAdmin)),
                        (_) => false,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  for (final membership in accounts.memberships) ...[
                    MembershipTile(
                      membership: membership,
                      isLoading: _opening == membership.id,
                      onTap: membership.canEnter && _opening == null ? () => _open(membership) : null,
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (accounts.memberships.isEmpty && !(user?.isSuperAdmin ?? false))
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        'You have no accounts yet. Register with an estate, school or event to get started.',
                        style: TextStyle(color: AppColors.textSecondary),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.pushNamed(context, AuthRoutes.register),
                    icon: const Icon(Icons.add_rounded, color: AppColors.brandRed),
                    label: const Text('Join another estate, school or event', style: TextStyle(color: AppColors.textPrimary)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => signOut(context),
                    child: const Text('Sign out', style: TextStyle(color: AppColors.textSecondary)),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// One account in a list: organisation, role, details and whether it can be opened.
class MembershipTile extends StatelessWidget {
  final Membership membership;
  final VoidCallback? onTap;
  final bool isLoading;
  final bool isCurrent;

  const MembershipTile({
    super.key,
    required this.membership,
    this.onTap,
    this.isLoading = false,
    this.isCurrent = false,
  });

  @override
  Widget build(BuildContext context) {
    final blocked = membership.blockedReason;
    final statusColor = membership.canEnter
        ? AppColors.success
        : membership.status == 'pending' || membership.organization.status == 'pending'
            ? AppColors.pending
            : AppColors.error;
    final statusText = membership.canEnter
        ? (isCurrent ? 'Current' : 'Active')
        : membership.status != 'active'
            ? _capitalize(membership.status)
            : _capitalize(membership.organization.status);

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isCurrent ? AppColors.brandRed : AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.brandRed.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(membership.role.icon, color: AppColors.brandRed),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      membership.organization.name,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [membership.roleLabel, ?membership.detail].join(' • '),
                      style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (blocked != null) ...[
                      const SizedBox(height: 6),
                      Text(blocked, style: TextStyle(fontSize: 12, color: statusColor)),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              if (isLoading)
                const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.brandRed))
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(statusText, style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static String _capitalize(String value) => value.isEmpty ? value : value[0].toUpperCase() + value.substring(1);
}

class _SuperAdminTile extends StatelessWidget {
  final VoidCallback onTap;

  const _SuperAdminTile({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.brandRed.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(UserRole.superAdmin.icon, color: AppColors.brandRed),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('PassPoint Platform', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                    SizedBox(height: 3),
                    Text('Super Admin', style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
