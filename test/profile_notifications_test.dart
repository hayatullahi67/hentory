import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:passpoint/core/models/account_models.dart';
import 'package:passpoint/core/services/account_service.dart';
import 'package:passpoint/core/services/notification_service.dart';
import 'package:passpoint/core/theme/app_theme.dart';
import 'package:passpoint/features/notifications/notifications_screen.dart';
import 'package:passpoint/features/profile/edit_profile_screen.dart';
import 'package:passpoint/features/profile/profile_screen.dart';
import 'package:passpoint/features/profile/widgets/profile_summary_card.dart';

Map<String, dynamic> organization({String type = 'estate', String name = 'Emerald Court'}) => {
      'id': 3,
      'type': type,
      'name': name,
      'status': 'active',
      'address': '1 Admiralty Way',
      'city': 'Lagos',
      'totalHouses': 120,
      'schoolType': type == 'school' ? 'primary' : null,
      'description': null,
    };

Map<String, dynamic> account(String role, String label, {Map<String, dynamic>? org, Map<String, dynamic>? pending}) => {
      'id': 1,
      'role': role,
      'roleLabel': label,
      'status': 'active',
      'canEnter': true,
      'organization': org ?? organization(),
      'house': role == 'resident'
          ? {
              'id': 9,
              'number': 'House 24',
              'street': {'id': 2, 'name': 'Block B'},
            }
          : null,
      'class': null,
      'event': null,
      'pendingChange': pending,
    };

void signIn(Map<String, dynamic> membership) {
  AccountService.instance.debugApply({
    'user': {
      'id': 7,
      'fullName': 'Ada Resident',
      'email': 'ada@example.com',
      'phone': '+2348000000002',
      'isSuperAdmin': false,
      'mustChangePassword': false,
      'emailVerified': true,
      'photoUrl': null,
    },
    'memberships': [membership],
    'activeMembership': membership,
  });
}

Widget app(Widget home) => MaterialApp(theme: AppTheme.darkTheme, home: home);

void main() {
  group('reading from the backend', () {
    test('a notification', () {
      final notification = AppNotification.fromJson({
        'id': 5,
        'type': 'visitor.arrived',
        'title': 'Your visitor has arrived',
        'body': 'Alice Smith was let in at the main gate.',
        'data': {'passId': 12},
        'organization': {'id': 3, 'name': 'Emerald Court', 'type': 'estate'},
        'read': false,
        'createdAt': '2026-10-14T09:00:00.000Z',
      });
      expect(notification.title, 'Your visitor has arrived');
      expect(notification.organizationName, 'Emerald Court');
      expect(notification.data['passId'], 12);
      expect(notification.read, isFalse);
      expect(notification.markedRead().read, isTrue);
    });

    test('house numbers that already say "House" are not repeated, and a move request is read', () {
      final membership = Membership.fromJson(account(
        'resident',
        'Estate Resident',
        pending: {
          'requestedAt': '2026-10-14T09:00:00.000Z',
          'house': {
            'id': 11,
            'number': 'House 11',
            'street': {'id': 2, 'name': 'Block B'},
          },
          'class': null,
        },
      ))!;
      expect(membership.detail, 'House 24, Block B');
      expect(membership.houseId, 9);
      expect(membership.streetId, 2);
      expect(membership.pendingChange, 'House 11, Block B');
      expect(membership.organization.city, 'Lagos');
      expect(membership.organization.totalHouses, 120);
    });

    test('"how long ago" reads naturally', () {
      final now = DateTime(2026, 10, 14, 12);
      expect(timeAgo(now.subtract(const Duration(seconds: 20)), now: now), 'just now');
      expect(timeAgo(now.subtract(const Duration(minutes: 5)), now: now), '5 min ago');
      expect(timeAgo(now.subtract(const Duration(hours: 3)), now: now), '3 h ago');
      expect(timeAgo(now.subtract(const Duration(days: 1)), now: now), 'yesterday');
      expect(timeAgo(DateTime(2026, 9, 1), now: now), '1/9/2026');
    });
  });

  group('profile screens show the real signed-in user', () {
    testWidgets('the dashboard card shows name, email, phone and the account in use', (tester) async {
      signIn(account('resident', 'Estate Resident'));
      await tester.pumpWidget(app(const Scaffold(body: ProfileSummaryCard())));
      await tester.pump();

      expect(find.text('Ada Resident'), findsOneWidget);
      expect(find.text('ada@example.com • +2348000000002'), findsOneWidget);
      expect(find.text('Estate Resident • Emerald Court • House 24, Block B'), findsOneWidget);
      expect(find.text('AR'), findsOneWidget);
    });

    testWidgets('the profile page lists details and every setting', (tester) async {
      signIn(account('resident', 'Estate Resident'));
      await tester.pumpWidget(app(const ProfileScreen()));
      await tester.pump();

      expect(find.text('My Profile'), findsOneWidget);
      expect(find.text('Confirmed'), findsOneWidget);
      expect(find.text('House 24, Block B'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Sign out of all devices'), 200);
      expect(find.text('Edit profile'), findsOneWidget);
      expect(find.text('Change password'), findsOneWidget);
      expect(find.text('Change email address'), findsOneWidget);
      expect(find.text('Notifications'), findsOneWidget);
    });

    testWidgets('an estate admin edits the estate as well as themselves', (tester) async {
      signIn(account('estate_admin', 'Estate Admin'));
      await tester.pumpWidget(app(const EditProfileScreen()));
      await tester.pump();

      expect(find.text('Your estate'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Emerald Court'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Lagos'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, '120'), findsOneWidget);
    });

    testWidgets('a resident asks to move house instead of typing an address', (tester) async {
      signIn(account('resident', 'Estate Resident'));
      await tester.pumpWidget(app(const EditProfileScreen()));
      await tester.pump();

      expect(find.text('Your house'), findsOneWidget);
      expect(find.textContaining("Moving needs your estate admin's approval"), findsOneWidget);
      expect(find.text('New street'), findsOneWidget);
      expect(find.text('Your estate'), findsNothing);
    });

    testWidgets('a school admin edits the school and its type', (tester) async {
      signIn(account('school_admin', 'School Admin', org: organization(type: 'school', name: 'Excellent Glory School')));
      await tester.pumpWidget(app(const EditProfileScreen()));
      await tester.pump();

      expect(find.text('Your school'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Excellent Glory School'), findsOneWidget);
      expect(find.text('Primary'), findsOneWidget);
    });
  });
}
