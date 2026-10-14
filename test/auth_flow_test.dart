import 'package:flutter_test/flutter_test.dart';
import 'package:passpoint/core/constants/enums.dart';
import 'package:passpoint/core/models/account_models.dart';
import 'package:passpoint/core/services/account_service.dart';
import 'package:passpoint/features/auth/auth_flow.dart';
import 'package:passpoint/features/auth/choose_account_screen.dart';
import 'package:passpoint/features/auth/choose_password_screen.dart';
import 'package:passpoint/features/auth/pending_approval_screen.dart';
import 'package:passpoint/features/auth/verify_email_screen.dart';
import 'package:passpoint/features/estate/screens/resident_dashboard_screen.dart';
import 'package:passpoint/features/super_admin/screens/super_admin_dashboard_screen.dart';

/// A user as the backend sends it.
Map<String, dynamic> userJson({bool superAdmin = false, bool mustChange = false, bool verified = true}) => {
      'id': 7,
      'fullName': 'Ola Oladimeji',
      'email': 'ola@example.com',
      'phone': null,
      'isSuperAdmin': superAdmin,
      'mustChangePassword': mustChange,
      'emailVerified': verified,
      'photoUrl': null,
    };

/// A membership as the backend sends it.
Map<String, dynamic> membershipJson({
  int id = 1,
  String role = 'resident',
  String status = 'active',
  String orgStatus = 'active',
  bool? canEnter,
}) =>
    {
      'id': id,
      'role': role,
      'roleLabel': 'Estate Resident',
      'status': status,
      'canEnter': canEnter ?? (status == 'active' && orgStatus == 'active'),
      'organization': {'id': 3, 'type': 'estate', 'name': 'Emerald Court', 'status': orgStatus},
      'house': {
        'id': 9,
        'number': '24',
        'street': {'id': 2, 'name': 'Palm Street'},
      },
      'class': null,
      'event': null,
    };

void signedInAs({
  Map<String, dynamic>? user,
  List<Map<String, dynamic>> memberships = const [],
  Map<String, dynamic>? active,
}) {
  AccountService.instance.debugApply({
    'user': user ?? userJson(),
    'memberships': memberships,
    'activeMembership': active,
  });
}

void main() {
  group('reading accounts from the backend', () {
    test('reads a resident account with its house', () {
      final membership = Membership.fromJson(membershipJson())!;
      expect(membership.role, UserRole.resident);
      expect(membership.organization.name, 'Emerald Court');
      expect(membership.detail, 'House 24, Palm Street');
      expect(membership.canEnter, isTrue);
      expect(membership.blockedReason, isNull);
    });

    test('explains why an account cannot be opened', () {
      expect(
        Membership.fromJson(membershipJson(status: 'pending'))!.blockedReason,
        'Waiting for the estate admin to approve you.',
      );
      expect(
        Membership.fromJson(membershipJson(role: 'estate_admin', status: 'pending', orgStatus: 'pending'))!.blockedReason,
        'Waiting for PassPoint to activate Emerald Court.',
      );
      expect(Membership.fromJson(membershipJson(status: 'rejected'))!.blockedReason, 'Your registration was not approved.');
      expect(Membership.fromJson(membershipJson(status: 'suspended'))!.blockedReason, 'This account has been suspended.');
    });

    test('maps every backend role to the app and back', () {
      for (final role in UserRole.values.where((r) => r != UserRole.superAdmin)) {
        expect(roleFromKey(role.apiKey), role);
      }
      expect(roleFromKey('something_else'), isNull);
    });

    test('school sign-up offers the Parent role', () {
      expect(OrganizationType.school.availableRoles, contains(UserRole.parent));
    });
  });

  group('where the user goes after signing in', () {
    test('an admin-created account must choose its own password first', () {
      signedInAs(user: userJson(mustChange: true), memberships: [membershipJson()], active: membershipJson());
      expect(nextScreenAfterSignIn(), isA<ChoosePasswordScreen>());
    });

    test('an unconfirmed email is confirmed next', () {
      signedInAs(user: userJson(verified: false), memberships: [membershipJson(status: 'pending')]);
      expect(nextScreenAfterSignIn(), isA<VerifyEmailScreen>());
    });

    test('an open account goes straight to its dashboard', () {
      signedInAs(memberships: [membershipJson()], active: membershipJson());
      expect(nextScreenAfterSignIn(), isA<ResidentDashboardScreen>());
    });

    test('a super admin with no other accounts goes to the console', () {
      signedInAs(user: userJson(superAdmin: true));
      expect(nextScreenAfterSignIn(), isA<SuperAdminDashboardScreen>());
    });

    test('a single account that is not approved yet shows the waiting screen', () {
      signedInAs(memberships: [membershipJson(status: 'pending')]);
      expect(nextScreenAfterSignIn(), isA<PendingApprovalScreen>());
    });

    test('several accounts are listed to choose from', () {
      signedInAs(memberships: [membershipJson(id: 1), membershipJson(id: 2, role: 'parent')]);
      expect(nextScreenAfterSignIn(), isA<ChooseAccountScreen>());
    });

    test('a super admin who also has accounts chooses between them', () {
      signedInAs(user: userJson(superAdmin: true), memberships: [membershipJson()]);
      expect(nextScreenAfterSignIn(), isA<ChooseAccountScreen>());
    });

    test('the signed-in name is used for the role being acted as', () {
      signedInAs(memberships: [membershipJson()], active: membershipJson());
      expect(AccountService.instance.nameForRole(UserRole.resident, fallback: 'x'), 'Ola Oladimeji');
      expect(AccountService.instance.nameForRole(UserRole.estateAdmin, fallback: 'x'), 'x');
    });
  });
}
