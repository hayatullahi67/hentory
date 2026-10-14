import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:passpoint/core/constants/enums.dart';
import 'package:passpoint/core/services/account_service.dart';
import 'package:passpoint/core/theme/app_theme.dart';
import 'package:passpoint/features/super_admin/data/admin_models.dart';
import 'package:passpoint/features/super_admin/screens/super_admin_dashboard_screen.dart';

void main() {
  group('reading super admin data from the backend', () {
    test('the platform dashboard', () {
      final dashboard = PlatformDashboard.fromJson({
        'users': {'total': 12, 'active': 11, 'suspended': 1},
        'organizations': {
          'total': 4,
          'pending': 1,
          'estate': {'total': 2, 'active': 1, 'pending': 1, 'suspended': 0, 'rejected': 0},
          'school': {'total': 1, 'active': 1, 'pending': 0, 'suspended': 0, 'rejected': 0},
          'event': {'total': 1, 'active': 1, 'pending': 0, 'suspended': 0, 'rejected': 0},
        },
        'pendingMemberships': 3,
        'today': {'gateEntries': 5, 'signIns': 9},
        'awaitingActivation': [
          {
            'id': 8,
            'type': 'estate',
            'name': 'Palm Grove',
            'createdAt': '2026-10-14T08:00:00.000Z',
            'admin': {'fullName': 'Bola Ade', 'email': 'bola@example.com'},
          },
        ],
      });
      expect(dashboard.usersTotal, 12);
      expect(dashboard.organizationsPending, 1);
      expect(dashboard.byType[OrganizationType.estate]!.pending, 1);
      expect(dashboard.byType[OrganizationType.school]!.active, 1);
      expect(dashboard.signInsToday, 9);
      expect(dashboard.awaitingActivation.single.adminName, 'Bola Ade');
    });

    test('an organisation and its details', () {
      final details = OrganizationDetails.fromJson({
        'organization': {
          'id': 3,
          'type': 'estate',
          'name': 'Emerald Court Estate',
          'status': 'active',
          'address': '1 Admiralty Way',
          'city': 'Lagos',
          'totalHouses': 120,
          'createdAt': '2026-10-01T08:00:00.000Z',
          'admin': {'id': 2, 'fullName': 'Demo Tester', 'email': 'tester@passpoint.test', 'phone': null},
        },
        'roleBreakdown': {'resident': 2},
        'counts': {'members': 3, 'streets': 2, 'houses': 4, 'classes': 0, 'visitorCodes': 7},
        'members': [
          {
            'id': 1,
            'role': 'resident',
            'roleLabel': 'Estate Resident',
            'status': 'active',
            'createdAt': '2026-10-01T08:00:00.000Z',
            'user': {'id': 3, 'fullName': 'Ada Resident', 'email': 'ada@example.com', 'phone': null, 'status': 'active'},
          },
        ],
      });
      expect(details.organization.place, '1 Admiralty Way, Lagos');
      expect(details.organization.admin.fullName, 'Demo Tester');
      expect(details.counts['visitorCodes'], 7);
      expect(details.members.single.roleLabel, 'Estate Resident');
    });

    test('a user, with no password anywhere', () {
      final user = PlatformUser.fromJson({
        'id': 3,
        'fullName': 'Ada Resident',
        'email': 'ada@example.com',
        'phone': '+2348000000002',
        'status': 'suspended',
        'isSuperAdmin': false,
        'mustChangePassword': true,
        'emailVerifiedAt': '2026-10-01T08:00:00.000Z',
        'lastLoginAt': null,
        'createdAt': '2026-10-01T08:00:00.000Z',
        'memberships': [
          {
            'id': 1,
            'role': 'resident',
            'roleLabel': 'Estate Resident',
            'status': 'active',
            'organization': {'id': 3, 'type': 'estate', 'name': 'Emerald Court Estate', 'status': 'active'},
          },
        ],
      });
      expect(user.status, 'suspended');
      expect(user.emailVerified, isTrue);
      expect(user.mustChangePassword, isTrue);
      expect(user.accounts.single.organizationName, 'Emerald Court Estate');
      expect(user.initials, 'AR');
    });

    test('audit and gate log lines', () {
      final audit = AuditEntry.fromJson({
        'id': 1,
        'time': '2026-10-14T09:00:00.000Z',
        'action': 'login.failed',
        'user': {'id': 3, 'fullName': 'Ada Resident', 'email': 'ada@example.com'},
        'ip': '102.89.1.1',
        'userAgent': 'Dart',
        'metadata': {'locked': false},
      });
      expect(audit.title, 'Login failed');
      expect(audit.isWarning, isTrue);
      expect(AuditEntry.fromJson({'id': 2, 'time': '2026-10-14T09:00:00.000Z', 'action': 'login.success', 'user': null}).isWarning, isFalse);

      final gate = PlatformGateEntry.fromJson({
        'id': 4,
        'time': '2026-10-14T09:00:00.000Z',
        'action': 'entry',
        'result': 'success',
        'reason': null,
        'code': 'DEMO22',
        'organization': {'id': 3, 'name': 'Emerald Court Estate'},
        'officer': {'id': 5, 'fullName': 'Officer Sam'},
        'visitorName': 'Alice Smith',
        'createdBy': {'fullName': 'Ada Resident', 'role': 'resident'},
      });
      expect(gate.organizationName, 'Emerald Court Estate');
      expect(gate.createdByName, 'Ada Resident');
      expect(gate.isDenied, isFalse);
    });

    test('platform rules with their allowed ranges', () {
      final settings = PlatformSetting.fromJson({
        'settings': {'passMaxWindowDays': 7, 'passMaxDaysAhead': 31},
        'rules': {
          'passMaxWindowDays': {'default': 7, 'min': 1, 'max': 30},
          'passMaxDaysAhead': {'default': 31, 'min': 1, 'max': 90},
        },
      });
      expect(settings.map((s) => s.key), ['passMaxWindowDays', 'passMaxDaysAhead']);
      expect(settings.first.label, 'Longest visitor code');
      expect(settings.last.max, 90);
    });
  });

  testWidgets('the super admin console has its five tabs', (tester) async {
    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    AccountService.instance.debugApply({
      'user': {'id': 1, 'fullName': 'Platform Admin', 'email': 'admin@passpoint.test', 'isSuperAdmin': true, 'emailVerified': true},
      'memberships': [],
      'activeMembership': null,
    });
    await tester.pumpWidget(MaterialApp(theme: AppTheme.darkTheme, home: const SuperAdminDashboardScreen()));
    await tester.pump();
    for (final tab in ['Pulse', 'Tenants', 'Users', 'Logs', 'Settings']) {
      expect(find.text(tab), findsWidgets);
    }
    expect(find.text('Platform Pulse'), findsOneWidget);
    expect(find.text('AWAITING ACTIVATION'), findsOneWidget);
  });
}
