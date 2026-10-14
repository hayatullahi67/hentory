import 'package:flutter/material.dart';
import '../../core/constants/enums.dart';
import 'welcome_role_picker_screen.dart';
import 'login_screen.dart';
import 'register_screen.dart';
import 'pending_approval_screen.dart';

// Dashboard imports
import '../super_admin/screens/super_admin_dashboard_screen.dart';
import '../estate/screens/estate_admin_dashboard_screen.dart';
import '../estate/screens/resident_dashboard_screen.dart';
import '../estate/screens/estate_security_dashboard_screen.dart';
import '../school/screens/school_admin_dashboard_screen.dart';
import '../school/screens/parent_dashboard_screen.dart';
import '../school/screens/teacher_class_roster_screen.dart';
import '../school/screens/school_security_dashboard_screen.dart';
import '../event/screens/event_organizer_dashboard_screen.dart';
import '../event/screens/event_security_dashboard_screen.dart';

Widget getDashboardForRole(UserRole role) {
  switch (role) {
    case UserRole.superAdmin:
      return const SuperAdminDashboardScreen();
    case UserRole.estateAdmin:
      return const EstateAdminDashboardScreen();
    case UserRole.resident:
      return const ResidentDashboardScreen();
    case UserRole.estateSecurity:
      return const EstateSecurityDashboardScreen();
    case UserRole.schoolAdmin:
      return const SchoolAdminDashboardScreen();
    case UserRole.parent:
      return const ParentDashboardScreen();
    case UserRole.teacher:
      return const TeacherClassRosterScreen();
    case UserRole.schoolSecurity:
      return const SchoolSecurityDashboardScreen();
    case UserRole.eventOrganizer:
      return const EventOrganizerDashboardScreen();
    case UserRole.eventSecurity:
      return const EventSecurityDashboardScreen();
  }
}

class AuthRoutes {
  AuthRoutes._();

  static const String welcome = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String pendingApproval = '/pending-approval';

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case welcome:
        return MaterialPageRoute(
          builder: (_) => const WelcomeRolePickerScreen(),
          settings: settings,
        );
      case login:
        return MaterialPageRoute(
          builder: (_) => const LoginScreen(),
          settings: settings,
        );
      case register:
        final role = settings.arguments as UserRole? ?? UserRole.resident;
        return MaterialPageRoute(
          builder: (_) => RegisterScreen(selectedRole: role),
          settings: settings,
        );
      case pendingApproval:
        final role = settings.arguments as UserRole? ?? UserRole.resident;
        return MaterialPageRoute(
          builder: (_) => PendingApprovalScreen(role: role),
          settings: settings,
        );
      default:
        return MaterialPageRoute(
          builder: (_) => const Scaffold(
            body: Center(
              child: Text('Route not found'),
            ),
          ),
        );
    }
  }
}
