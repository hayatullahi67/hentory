import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:passpoint/core/services/account_service.dart';
import 'package:passpoint/core/theme/app_theme.dart';
import 'package:passpoint/features/school/data/school_models.dart';
import 'package:passpoint/features/school/screens/parent_dashboard_screen.dart';
import 'package:passpoint/features/school/screens/school_admin_dashboard_screen.dart';
import 'package:passpoint/features/school/screens/school_security_dashboard_screen.dart';
import 'package:passpoint/features/school/screens/teacher_class_roster_screen.dart';

/// A student exactly as the backend sends it.
Map<String, dynamic> studentJson({String status = 'active', Map<String, dynamic>? today}) => {
      'id': 5,
      'code': 'STUDEMO1',
      'qrData': 'PP1.s.4.STUDEMO1.0123456789abcdef',
      'fullName': 'David Okafor',
      'status': status,
      'releaseMode': 'authorized_pickup',
      'photoUrl': null,
      'class': {'id': 2, 'name': 'Primary 3'},
      'parent': {'membershipId': 9, 'fullName': 'Ada Okafor', 'phone': '+2348000000003'},
      'today': today ?? {'status': 'present', 'checkInAt': '2026-10-15T06:45:00.000Z', 'checkOutAt': null, 'releaseType': null, 'onCampus': true},
      'createdAt': '2026-10-01T08:00:00.000Z',
    };

Map<String, dynamic> pickupJson({String status = 'active'}) => {
      'id': 3,
      'code': 'PICK22',
      'qrData': 'PP1.p.4.PICK22.0123456789abcdef',
      'status': status,
      'student': {'id': 5, 'fullName': 'David Okafor', 'class': {'id': 2, 'name': 'Primary 3'}},
      'parent': {'id': 9, 'fullName': 'Ada Okafor', 'phone': null},
      'collectorName': 'Tunde Bakare',
      'collectorPhone': '+2348031112222',
      'relationship': 'uncle',
      'notes': 'Red car',
      'validFrom': '2026-10-15T12:00:00.000Z',
      'validTo': '2026-10-15T15:00:00.000Z',
      'usedAt': null,
      'releasedBy': null,
      'createdAt': '2026-10-15T08:00:00.000Z',
    };

void signInAs(String role) {
  final membership = {
    'id': 1,
    'role': role,
    'roleLabel': role,
    'status': 'active',
    'canEnter': true,
    'organization': {'id': 4, 'type': 'school', 'name': 'Excellent Glory School', 'status': 'active'},
    'house': null,
    'class': role == 'teacher' ? {'id': 2, 'name': 'Primary 3'} : null,
    'event': null,
  };
  AccountService.instance.debugApply({
    'user': {'id': 7, 'fullName': 'Ada Okafor', 'email': 'ada@example.com', 'emailVerified': true},
    'memberships': [membership],
    'activeMembership': membership,
  });
}

void tallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 3000);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
}

Widget app(Widget home) => MaterialApp(theme: AppTheme.darkTheme, home: home);

void main() {
  group('reading school data from the backend', () {
    test('a student with today\'s status', () {
      final student = Student.fromJson(studentJson());
      expect(student.code, 'STUDEMO1');
      expect(student.qrData, startsWith('PP1.s.'));
      expect(student.className, 'Primary 3');
      expect(student.parentName, 'Ada Okafor');
      expect(student.releaseMode, ReleaseMode.authorizedPickup);
      expect(student.today.onCampus, isTrue);
      expect(student.today.label, startsWith('At school since'));
      expect(student.initials, 'DO');
    });

    test('a day: absent, not arrived, gone home', () {
      expect(SchoolDayStatus.fromJson({'status': 'absent', 'onCampus': false}).label, 'Absent today');
      expect(SchoolDayStatus.fromJson({'status': 'not_marked', 'onCampus': false}).label, 'Not arrived yet');
      final gone = SchoolDayStatus.fromJson({
        'status': 'present',
        'checkInAt': '2026-10-15T06:45:00.000Z',
        'checkOutAt': '2026-10-15T13:05:00.000Z',
        'releaseType': 'pickup_pass',
        'onCampus': false,
      });
      expect(gone.label, contains('with a pickup pass'));
    });

    test('a pickup pass and the message sent to the collector', () {
      final pass = PickupPass.fromJson(pickupJson());
      expect(pass.relationshipLabel, 'Uncle');
      expect(pass.canRevoke, isTrue);
      final text = pass.shareText(schoolName: 'Excellent Glory School');
      expect(text, contains('Your one-time Hentory pickup code :PICK22'));
      expect(text, contains('David Okafor'));
      expect(text, contains('Service delivered by Hentory'));
      expect(PickupPass.fromJson(pickupJson(status: 'used')).statusLabel, 'Used');
    });

    test('a gate check of a pickup pass', () {
      final lookup = SchoolGateLookup.fromJson({
        'kind': 'pickup_pass',
        'verdict': 'valid',
        'message': 'This code is valid.',
        'canCheckIn': false,
        'canRelease': true,
        'student': studentJson(),
        'pickupPass': pickupJson(),
      });
      expect(lookup.canAct, isTrue);
      expect(lookup.pickupPass!.collectorName, 'Tunde Bakare');
      expect(lookup.student!.fullName, 'David Okafor');
    });

    test('a gate log line, a class roster and attendance history', () {
      final log = SchoolGateLogEntry.fromJson({
        'id': 1,
        'time': '2026-10-15T13:05:00.000Z',
        'action': 'release',
        'result': 'success',
        'reason': null,
        'code': 'PICK22',
        'student': {'id': 5, 'fullName': 'David Okafor', 'class': 'Primary 3'},
        'collector': {'name': 'Tunde Bakare', 'relationship': 'uncle'},
        'officer': {'id': 8, 'fullName': 'Officer David'},
      });
      expect(log.isRelease, isTrue);
      expect(log.collectorRelationship, 'Uncle');
      expect(SchoolGateLogEntry.fromJson({'id': 2, 'time': '2026-10-15T07:00:00.000Z', 'result': 'denied', 'reason': 'pickup_pass_required', 'code': 'X', 'officer': {'fullName': 'O'}}).reasonText, 'Needs a pickup pass');

      final roster = ClassRoster.fromJson({
        'class': {'id': 2, 'name': 'Primary 3'},
        'date': '2026-10-15',
        'summary': {},
        'roster': [
          {'studentId': 5, 'fullName': 'David Okafor', 'code': 'STUDEMO1', 'releaseMode': 'school_bus', 'status': 'late', 'onCampus': true},
          {'studentId': 6, 'fullName': 'Sarah Okafor', 'code': 'STUDEMO2', 'releaseMode': 'self_release', 'status': 'not_marked', 'onCampus': false},
        ],
      });
      expect(roster.count('late'), 1);
      expect(roster.entries.first.releaseMode, ReleaseMode.schoolBus);

      final history = AttendanceHistory.fromJson({
        'from': '2026-09-15',
        'to': '2026-10-15',
        'summary': {'present': 18, 'late': 2, 'absent': 1},
        'records': [
          {'date': '2026-10-15', 'status': 'late', 'checkInAt': '2026-10-15T07:40:00.000Z', 'checkOutAt': null, 'releaseType': null},
        ],
      });
      expect(history.present, 18);
      expect(history.records.single.status, 'late');
    });

    test('admin data: classes, members, class moves and alerts', () {
      final schoolClass = SchoolClassInfo.fromJson({
        'id': 2,
        'name': 'Primary 3',
        'teacherCount': 1,
        'teachers': [{'membershipId': 4, 'fullName': 'Mr Johnson'}],
        'studentCount': 20,
        'today': {'present': 18, 'absent': 1, 'notMarked': 1},
      });
      expect(schoolClass.teachers.single.fullName, 'Mr Johnson');
      expect(schoolClass.presentToday, 18);

      final member = SchoolMember.fromJson({
        'id': 4,
        'role': 'parent',
        'roleLabel': 'Parent',
        'status': 'active',
        'user': {'id': 9, 'fullName': 'Ada Okafor', 'email': 'ada@example.com', 'phone': null, 'lastLoginAt': null},
        'class': null,
        'childrenCount': 2,
      });
      expect(member.childrenCount, 2);

      final move = ClassChangeRequest.fromJson({
        'membershipId': 4,
        'user': {'fullName': 'Mr Johnson'},
        'current': {'house': null, 'class': {'id': 2, 'name': 'Primary 3'}},
        'requested': {'house': null, 'class': {'id': 3, 'name': 'Primary 4'}},
      });
      expect(move.from, 'Primary 3');
      expect(move.to, 'Primary 4');

      final alert = SchoolNotice.fromJson({
        'id': 1,
        'category': 'safety_alert',
        'title': 'Safety Alert',
        'message': 'Gate closed early.',
        'postedBy': 'Head Teacher',
        'createdAt': '2026-10-15T08:00:00.000Z',
      });
      expect(alert.look.$2, isNot(equals(alert.look.$1)));
      expect(schoolDay(DateTime(2026, 3, 5)), '2026-03-05');
    });
  });

  group('school screens', () {
    testWidgets('the parent sees children, pickup passes, activity and profile', (tester) async {
      tallScreen(tester);
      signInAs('parent');
      await tester.pumpWidget(app(const ParentDashboardScreen()));
      await tester.pump();
      for (final tab in ['Students', 'Pickups', 'Activity', 'Profile']) {
        expect(find.text(tab), findsWidgets);
      }
      expect(find.text('Enrol a Student'), findsOneWidget);
      expect(find.text('Pickup Pass'), findsOneWidget);
    });

    testWidgets('the teacher starts on the attendance roster', (tester) async {
      tallScreen(tester);
      signInAs('teacher');
      await tester.pumpWidget(app(const TeacherClassRosterScreen()));
      await tester.pump();
      for (final tab in ['Roster', 'Students', 'Activity', 'Profile']) {
        expect(find.text(tab), findsWidgets);
      }
    });

    testWidgets('school security can scan or type a code', (tester) async {
      tallScreen(tester);
      signInAs('school_security');
      await tester.pumpWidget(app(const SchoolSecurityDashboardScreen()));
      await tester.pump();
      expect(find.text('Scan Card or Pickup Pass'), findsOneWidget);
      expect(find.text('Input Code'), findsOneWidget);
    });

    testWidgets('the school admin has six tabs and quick actions', (tester) async {
      tallScreen(tester);
      signInAs('school_admin');
      await tester.pumpWidget(app(const SchoolAdminDashboardScreen()));
      await tester.pump();
      for (final tab in ['Overview', 'Approvals', 'Students', 'Staff', 'Gate Log', 'Settings']) {
        expect(find.text(tab), findsWidgets);
      }
      expect(find.text('Add Student'), findsOneWidget);
      expect(find.text('Create User'), findsOneWidget);
      expect(find.text('Send Alert'), findsOneWidget);
    });
  });
}
