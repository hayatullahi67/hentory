import 'package:flutter/material.dart';
import '../../core/api/api.dart';
import '../../core/constants/enums.dart';
import '../../core/services/account_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/push_service.dart';
import '../../core/theme/app_colors.dart';
import '../notifications/notifications_screen.dart';
import 'auth_routes.dart';
import 'choose_account_screen.dart';
import 'choose_password_screen.dart';
import 'pending_approval_screen.dart';
import 'verify_email_screen.dart';

/// Decides where a signed-in user goes next, in this order:
/// 1. choose their own password, if an admin set it;
/// 2. confirm their email, if not done yet;
/// 3. straight into the dashboard, when one account is already open;
/// 4. the super admin console, for a super admin with no other accounts;
/// 5. the "waiting for approval" screen, when their only account is not open yet;
/// 6. otherwise, the list of their accounts to choose from.
Widget nextScreenAfterSignIn() {
  final accounts = AccountService.instance;
  final user = accounts.user;
  if (user == null) return const _BackToWelcome();
  if (user.mustChangePassword) return const ChoosePasswordScreen();
  if (!user.emailVerified) return const VerifyEmailScreen();

  final active = accounts.activeMembership;
  if (active != null && active.canEnter) return getDashboardForRole(active.role);

  final memberships = accounts.memberships;
  if (user.isSuperAdmin && memberships.isEmpty) return getDashboardForRole(UserRole.superAdmin);
  if (memberships.length == 1 && !memberships.first.canEnter && !user.isSuperAdmin) {
    return PendingApprovalScreen(membership: memberships.first);
  }
  return const ChooseAccountScreen();
}

/// Replaces everything on screen with the next step for the signed-in user.
void continueAfterSignIn(BuildContext context) {
  final user = AccountService.instance.user;
  final ready = user != null && !user.mustChangePassword;
  // Pushes and the unread badge, once the account can actually be used.
  if (ready) {
    PushService.instance.registerDevice();
    NotificationService.instance.refreshUnreadCount();
  }
  final navigator = Navigator.of(context);
  navigator.pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => nextScreenAfterSignIn()),
    (_) => false,
  );
  // The app was opened by tapping a notification: show it now.
  if (ready && user.emailVerified && PushService.instance.takeLaunchTap()) {
    navigator.push(MaterialPageRoute(builder: (_) => const NotificationsScreen()));
  }
}

/// Signs out of this phone and returns to the welcome screen.
Future<void> signOut(BuildContext context, {bool everywhere = false}) async {
  final navigator = Navigator.of(context);
  if (everywhere) {
    await AccountService.instance.logoutEverywhere();
  } else {
    await AccountService.instance.logout();
  }
  navigator.pushNamedAndRemoveUntil(AuthRoutes.welcome, (_) => false);
}

/// Shows a backend error (or any failure) as a red message at the bottom.
void showErrorSnack(BuildContext context, Object error) {
  final message = error is ApiException
      ? error.message
      : error is String
          ? error
          : 'Something went wrong. Please try again.';
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), backgroundColor: AppColors.error, behavior: SnackBarBehavior.floating));
}

/// Shows a short confirmation at the bottom.
void showSuccessSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), backgroundColor: AppColors.success, behavior: SnackBarBehavior.floating));
}

class _BackToWelcome extends StatefulWidget {
  const _BackToWelcome();

  @override
  State<_BackToWelcome> createState() => _BackToWelcomeState();
}

class _BackToWelcomeState extends State<_BackToWelcome> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pushNamedAndRemoveUntil(AuthRoutes.welcome, (_) => false);
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold(body: SizedBox.shrink());
}
