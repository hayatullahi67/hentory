import 'package:flutter/material.dart';
import '../constants/enums.dart';
import '../models/account_models.dart';
import '../services/account_service.dart';
import '../theme/app_colors.dart';
import '../../features/auth/auth_flow.dart';
import '../../features/auth/auth_routes.dart';
import '../../features/auth/choose_account_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/profile/profile_screen.dart';

/// The account menu: who is signed in, their accounts to switch between,
/// joining another organisation, and signing out.
class AccountSwitcherSheet extends StatefulWidget {
  const AccountSwitcherSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => const AccountSwitcherSheet(),
    );
  }

  @override
  State<AccountSwitcherSheet> createState() => _AccountSwitcherSheetState();
}

class _AccountSwitcherSheetState extends State<AccountSwitcherSheet> {
  int? _switching;

  Future<void> _switchTo(Membership membership) async {
    final navigator = Navigator.of(context);
    setState(() => _switching = membership.id);
    try {
      await AccountService.instance.selectMembership(membership.id);
      navigator.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => nextScreenAfterSignIn()), (_) => false);
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _switching = null);
    }
  }

  Widget _shortcut(BuildContext context, IconData icon, String label, Widget screen) {
    return OutlinedButton.icon(
      onPressed: () {
        final navigator = Navigator.of(context);
        navigator.pop();
        navigator.push(MaterialPageRoute(builder: (_) => screen));
      },
      icon: Icon(icon, color: AppColors.brandRed, size: 18),
      label: Text(label, style: const TextStyle(color: AppColors.textPrimary, fontSize: 13)),
      style: OutlinedButton.styleFrom(
        side: const BorderSide(color: AppColors.border),
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accounts = AccountService.instance;
    return AnimatedBuilder(
      animation: accounts,
      builder: (context, _) {
        final user = accounts.user;
        final active = accounts.activeMembership;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                if (user != null)
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: AppColors.brandRed,
                        child: Text(user.initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.fullName,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              user.email,
                              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _shortcut(context, Icons.person_rounded, 'My Profile', const ProfileScreen()),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _shortcut(context, Icons.notifications_rounded, 'Notifications', const NotificationsScreen()),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text(
                  'Your accounts',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 0.4),
                ),
                const SizedBox(height: 10),
                if (user?.isSuperAdmin ?? false) ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(UserRole.superAdmin.icon, color: AppColors.brandRed),
                    title: const Text('PassPoint Platform', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
                    subtitle: const Text('Super Admin', style: TextStyle(color: AppColors.textSecondary)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                    onTap: () => Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => getDashboardForRole(UserRole.superAdmin)),
                      (_) => false,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                for (final membership in accounts.memberships) ...[
                  MembershipTile(
                    membership: membership,
                    isCurrent: membership.id == active?.id,
                    isLoading: _switching == membership.id,
                    onTap: membership.canEnter && membership.id != active?.id && _switching == null
                        ? () => _switchTo(membership)
                        : null,
                  ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.pushNamed(context, AuthRoutes.register);
                  },
                  icon: const Icon(Icons.add_rounded, color: AppColors.brandRed),
                  label: const Text('Join another estate, school or event', style: TextStyle(color: AppColors.textPrimary)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.border),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: () => signOut(context),
                  icon: const Icon(Icons.logout_rounded, color: AppColors.error),
                  label: const Text('Sign out', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold)),
                ),
                TextButton(
                  onPressed: () => signOut(context, everywhere: true),
                  child: const Text('Sign out of all devices', style: TextStyle(color: AppColors.textSecondary)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The round initial in a dashboard's app bar that opens the account menu.
class AccountSwitchAppBarButton extends StatelessWidget {
  const AccountSwitchAppBarButton({super.key});

  @override
  Widget build(BuildContext context) {
    final accountService = AccountService.instance;

    return AnimatedBuilder(
      animation: accountService,
      builder: (context, child) {
        final user = accountService.user;
        final active = accountService.activeMembership;
        final name = user?.fullName ?? '';
        final role = active?.roleLabel ?? (user?.isSuperAdmin ?? false ? UserRole.superAdmin.title : '');

        return IconButton(
          tooltip: name.isEmpty ? 'Accounts' : 'Switch Account ($name${role.isEmpty ? '' : ' • $role'})',
          onPressed: () => AccountSwitcherSheet.show(context),
          icon: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.brandRed, width: 1.8),
              boxShadow: [BoxShadow(color: AppColors.brandRed.withValues(alpha: 0.2), blurRadius: 6)],
            ),
            child: Center(
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : 'P',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
          ),
        );
      },
    );
  }
}
