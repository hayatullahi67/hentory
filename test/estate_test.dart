import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:passpoint/core/services/account_service.dart';
import 'package:passpoint/core/theme/app_theme.dart';
import 'package:passpoint/features/estate/data/estate_models.dart';
import 'package:passpoint/features/estate/screens/estate_admin_dashboard_screen.dart';
import 'package:passpoint/features/estate/screens/estate_security_dashboard_screen.dart';
import 'package:passpoint/features/estate/screens/issue_pass_screen.dart';
import 'package:passpoint/features/estate/screens/resident_dashboard_screen.dart';
import 'package:passpoint/features/estate/screens/streets_houses_screen.dart';
import 'package:passpoint/features/estate/widgets/estate_ui.dart';
import 'package:passpoint/features/estate/widgets/visitor_pass_sheet.dart';

/// A visitor code exactly as the backend sends it.
Map<String, dynamic> passJson({String status = 'active', String number = 'House 24'}) => {
      'id': 12,
      'code': 'DEMO22',
      'qrData': 'PP1.v.3.DEMO22.abcdef0123456789',
      'visitorName': 'Alice Smith',
      'phone': '+2348031234567',
      'purpose': 'delivery',
      'status': status,
      'validFrom': '2026-10-14T08:00:00.000Z',
      'validTo': '2026-10-14T14:00:00.000Z',
      'house': {
        'id': 9,
        'number': number,
        'street': {'id': 2, 'name': 'Block B'},
      },
      'host': {'id': 7, 'fullName': 'Ada Resident'},
      'createdBy': {'id': 7, 'fullName': 'Ada Resident', 'role': 'resident', 'roleLabel': 'Resident'},
      'admittedBy': null,
      'checkedInAt': null,
      'checkedOutAt': null,
      'createdAt': '2026-10-14T07:00:00.000Z',
    };

void signInAs(String role) {
  final membership = {
    'id': 1,
    'role': role,
    'roleLabel': role,
    'status': 'active',
    'canEnter': true,
    'organization': {'id': 3, 'type': 'estate', 'name': 'Emerald Court Estate', 'status': 'active'},
    'house': null,
    'class': null,
    'event': null,
  };
  AccountService.instance.debugApply({
    'user': {'id': 7, 'fullName': 'Ada Resident', 'email': 'ada@example.com', 'emailVerified': true},
    'memberships': [membership],
    'activeMembership': membership,
  });
}

Widget app(Widget home) => MaterialApp(theme: AppTheme.darkTheme, home: home);

/// A tall phone-sized screen, so whole pages are built at once.
void tallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 3000);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
}

void main() {
  group('reading estate data from the backend', () {
    test('a visitor code', () {
      final pass = VisitorPass.fromJson(passJson());
      expect(pass.code, 'DEMO22');
      expect(pass.qrData, startsWith('PP1.v.'));
      expect(pass.purpose, PassPurpose.delivery);
      expect(pass.status, PassStatus.active);
      expect(pass.house.label, 'House 24, Block B');
      expect(pass.hostName, 'Ada Resident');
      expect(pass.createdByRoleLabel, 'Resident');
      expect(pass.canRevoke, isTrue);
      expect(VisitorPass.fromJson(passJson(status: 'checked_in')).status.label, 'Inside');
      expect(VisitorPass.fromJson(passJson(number: '7')).house.label, 'House 7, Block B');
    });

    test('the message sent to a visitor has the code, location and time', () {
      final pass = VisitorPass.fromJson(passJson());
      final text = pass.shareText(estateName: 'Emerald Court Estate', estateAddress: '12 Admiralty Way, Lekki', city: 'Lagos');
      final lines = text.split('\n');
      expect(lines[0], 'Hello Alice Smith,');
      expect(lines[2], 'Your one-time Hentory code :DEMO22');
      expect(lines[4], 'Address: House 24, Block B, Emerald Court Estate, 12 Admiralty Way, Lekki, Lagos');
      expect(lines[5], startsWith('Valid: '));
      expect(text, contains('To use Hentory in your community or school, please contact: hentoryapp@gmail.com'));
      expect(lines.last, 'Service delivered by Hentory');

      // No estate address on file, or one that already names the city.
      expect(pass.shareText(estateName: 'Emerald Court Estate'), contains('Address: House 24, Block B, Emerald Court Estate\n'));
      expect(pass.shareText(estateName: 'E', estateAddress: '1 Road, Lagos', city: 'Lagos'), contains('Address: House 24, Block B, E, 1 Road, Lagos\n'));
    });

    test('a gate check result', () {
      final lookup = GateLookup.fromJson({'verdict': 'expired', 'canAdmit': false, 'message': 'This code has expired.', 'pass': passJson()});
      expect(lookup.canAdmit, isFalse);
      expect(lookup.pass!.visitorName, 'Alice Smith');
      final unknown = GateLookup.fromJson({'verdict': 'invalid', 'canAdmit': false, 'message': 'This code was not found.', 'pass': null});
      expect(unknown.pass, isNull);
    });

    test('a gate log line shows who issued the code and which officer handled it', () {
      final log = GateLogEntry.fromJson({
        'id': 1,
        'time': '2026-10-14T09:00:00.000Z',
        'action': 'entry',
        'result': 'denied',
        'reason': 'forged_qr',
        'code': 'DEMO22',
        'visitorName': 'Alice Smith',
        'house': {'id': 9, 'number': 'House 24', 'street': 'Block B'},
        'host': 'Ada Resident',
        'createdBy': {'fullName': 'Ada Resident', 'role': 'resident', 'roleLabel': 'Resident'},
        'officer': {'id': 5, 'fullName': 'Officer Sam'},
      });
      expect(log.isDenied, isTrue);
      expect(log.houseLabel, 'House 24, Block B');
      expect(log.createdByName, 'Ada Resident');
      expect(log.officerName, 'Officer Sam');
      expect(log.reasonText, 'Fake QR code');
    });

    test('dashboard numbers, streets, members and move requests', () {
      final dashboard = EstateDashboard({'users': 5, 'streets': 2, 'houses': 4, 'recentPasses': [passJson()]});
      expect(dashboard.users, 5);
      expect(dashboard.insideNow, 0);
      expect(dashboard.recentPasses.single.code, 'DEMO22');

      final street = EstateStreet.fromJson({
        'id': 2,
        'name': 'Block B',
        'houses': [
          {'id': 9, 'number': 'House 24', 'residentCount': 1},
          {'id': 10, 'number': 'House 11', 'residentCount': 0},
        ],
      });
      expect(street.occupied, 1);

      final member = EstateMember.fromJson({
        'id': 4,
        'role': 'estate_security',
        'status': 'active',
        'assignedGate': 'Main Gate',
        'shift': null,
        'createdAt': '2026-10-14T07:00:00.000Z',
        'user': {'id': 5, 'fullName': 'Sam Okon', 'email': 'sam@example.com', 'phone': null, 'lastLoginAt': null},
        'house': null,
      });
      expect(member.isSecurity, isTrue);
      expect(member.initials, 'SO');

      final move = ChangeRequest.fromJson({
        'membershipId': 8,
        'user': {'fullName': 'Ada Resident', 'email': 'ada@example.com'},
        'requestedAt': '2026-10-14T07:00:00.000Z',
        'current': {'house': {'id': 9, 'number': 'House 24', 'street': {'id': 2, 'name': 'Block B'}}, 'class': null},
        'requested': {'house': {'id': 10, 'number': 'House 11', 'street': {'id': 2, 'name': 'Block B'}}, 'class': null},
      });
      expect(move.from, 'House 24, Block B');
      expect(move.to, 'House 11, Block B');
    });

    test('house numbers can be typed as lists and ranges', () {
      expect(parseHouseNumbers('1-3, 7'), ['1', '2', '3', '7']);
      expect(parseHouseNumbers('House 3, Flat B\nFlat B'), ['House 3', 'Flat B']);
      expect(parseHouseNumbers(' , '), isEmpty);
    });

    test('time windows read naturally', () {
      final from = DateTime(2026, 10, 14, 9);
      expect(formatWindow(from, DateTime(2026, 10, 14, 15)), '14 Oct, 9:00 AM – 3:00 PM');
      expect(formatWindow(from, DateTime(2026, 10, 15, 9)), '14 Oct, 9:00 AM – 15 Oct, 9:00 AM');
      expect(formatPassTime(DateTime(2026, 1, 1, 0, 5)), '12:05 AM');
    });
  });

  group('estate screens', () {
    testWidgets('the resident dashboard has its five tabs', (tester) async {
      tallScreen(tester);
      signInAs('resident');
      await tester.pumpWidget(app(const ResidentDashboardScreen()));
      await tester.pump();
      for (final tab in ['Home', 'Passes', 'Create Pass', 'Activity', 'Profile']) {
        expect(find.text(tab), findsWidgets);
      }
      expect(find.text('Expecting a Visitor?'), findsOneWidget);
    });

    testWidgets('a visitor code needs a name before anything is sent', (tester) async {
      tallScreen(tester);
      signInAs('resident');
      await tester.pumpWidget(app(const Scaffold(body: IssuePassForm())));
      await tester.pump();
      await tester.tap(find.text("Create Visitor's Code"));
      await tester.pump();
      expect(find.text("Enter the visitor's name"), findsOneWidget);
    });

    testWidgets('the admin chooses the street and house a visitor is going to', (tester) async {
      tallScreen(tester);
      signInAs('estate_admin');
      await tester.pumpWidget(app(const Scaffold(body: IssuePassForm(forAdmin: true))));
      await tester.pump();
      expect(find.text('Street'), findsOneWidget);
      expect(find.text('House'), findsOneWidget);
    });

    testWidgets('the security terminal offers scanning and typing a code', (tester) async {
      tallScreen(tester);
      signInAs('estate_security');
      await tester.pumpWidget(app(const EstateSecurityDashboardScreen()));
      await tester.pump();
      expect(find.text('Scan QR Code'), findsOneWidget);
      expect(find.text('Input Code'), findsOneWidget);
      for (final tab in ['Terminal', 'Inside', 'Expected', 'Log', 'Profile']) {
        expect(find.text(tab), findsWidgets);
      }
    });

    testWidgets('the admin console has its six tabs and quick actions', (tester) async {
      tallScreen(tester);
      signInAs('estate_admin');
      await tester.pumpWidget(app(const EstateAdminDashboardScreen()));
      await tester.pump();
      for (final tab in ['Overview', 'Residents', 'Approvals', 'Gate Logs', 'Portal', 'Settings']) {
        expect(find.text(tab), findsWidgets);
      }
      expect(find.text('Issue Code'), findsOneWidget);
      expect(find.text('Create User'), findsOneWidget);
      expect(find.text('Streets & Houses'), findsWidgets);
    });

    testWidgets('changing a filter while a page is loading still shows the new results', (tester) async {
      final slow = Completer<Paged<String>>();
      var filter = 'old';
      late StateSetter rebuild;
      await tester.pumpWidget(app(Scaffold(
        body: StatefulBuilder(builder: (context, setState) {
          rebuild = setState;
          return PagedList<String>(
            reloadKey: filter,
            load: (_) => filter == 'old' ? slow.future : Future.value(const Paged(items: ['new result'], total: 1, page: 1, pageSize: 20)),
            itemBuilder: (_, item) => Text(item),
            empty: const Text('nothing'),
          );
        }),
      )));
      rebuild(() => filter = 'new');
      await tester.pumpAndSettle();
      slow.complete(const Paged(items: ['old result'], total: 1, page: 1, pageSize: 20));
      await tester.pumpAndSettle();
      expect(find.text('new result'), findsOneWidget);
      expect(find.text('old result'), findsNothing);
    });

    testWidgets('a failed load shows a retry button instead of crashing', (tester) async {
      await tester.pumpWidget(app(Scaffold(
        body: PagedList<int>(
          load: (_) async => throw Exception('offline'),
          itemBuilder: (_, i) => Text('$i'),
          empty: const Text('empty'),
        ),
      )));
      await tester.pumpAndSettle();
      expect(find.text('Try again'), findsOneWidget);
    });
  });

  group('exit codes', () {
    Map<String, dynamic> insideJson({String? exitCode, DateTime? until}) => {
          ...passJson(status: 'checked_in'),
          'checkedInAt': '2026-10-14T09:00:00.000Z',
          'exitCode': exitCode,
          'exitQrData': exitCode == null ? null : 'PP1.x.3.$exitCode.abcdef0123456789',
          'exitCodeValidTo': until?.toUtc().toIso8601String(),
        };

    test('a visitor inside can be given an exit code that works for a while', () {
      final until = DateTime(2026, 10, 14, 11, 30);
      final pass = VisitorPass.fromJson(insideJson(exitCode: '4829173', until: until));
      expect(pass.canGetExitCode, isTrue);
      expect(pass.exitCode, '4829173');
      expect(pass.exitCodeWorksAt(DateTime(2026, 10, 14, 11)), isTrue);
      expect(pass.exitCodeWorksAt(DateTime(2026, 10, 14, 12)), isFalse);

      final lines = pass.exitShareText(estateName: 'Emerald Court Estate').split('\n');
      expect(lines[0], 'Hello Alice Smith,');
      expect(lines[2], 'Your one-time Hentory exit code :4829173');
      expect(lines, contains('Address: Emerald Court Estate'));
      expect(lines.any((l) => l.startsWith('Valid until: ')), isTrue);
      expect(lines, contains('To use Hentory in your community or school, please contact: hentoryapp@gmail.com'));
      expect(lines.last, 'Service delivered by Hentory');

      // Not inside: no exit code to make.
      expect(VisitorPass.fromJson(passJson()).canGetExitCode, isFalse);
      expect(VisitorPass.fromJson(passJson()).exitCode, isNull);
    });

    test('the gate tells an exit code from an entry code', () {
      final exit = GateLookup.fromJson({
        'kind': 'exit',
        'verdict': 'valid',
        'canAdmit': false,
        'canLetOut': true,
        'message': 'This exit code is valid. The visitor may leave.',
        'pass': insideJson(),
      });
      expect(exit.isExit, isTrue);
      expect(exit.canLetOut, isTrue);
      expect(exit.canAdmit, isFalse);

      final entry = GateLookup.fromJson({'kind': 'entry', 'verdict': 'valid', 'canAdmit': true, 'canLetOut': false, 'message': '', 'pass': passJson()});
      expect(entry.isExit, isFalse);
      expect(entry.canLetOut, isFalse);
    });

    test('exits show plainly in the gate log', () {
      GateLogEntry log(String result, String reason) => GateLogEntry.fromJson(
          {'id': 1, 'time': '2026-10-14T10:00:00.000Z', 'action': 'exit', 'result': result, 'reason': reason, 'code': '4829173', 'officer': {'fullName': 'Officer'}});
      expect(log('success', 'exit code').reasonText, 'Left with an exit code');
      expect(log('success', 'no exit code: Resident not answering').reasonText, 'No exit code: Resident not answering');
      expect(log('denied', 'already_left').reasonText, 'Visitor already left');
    });

    Future<void> openSheet(WidgetTester tester, Map<String, dynamic> json, {required bool canManage}) async {
      tallScreen(tester);
      signInAs('resident');
      await tester.pumpWidget(app(Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showVisitorPassSheet(context, VisitorPass.fromJson(json), canManage: canManage),
            child: const Text('Open'),
          ),
        ),
      )));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
    }

    testWidgets('the resident can make an exit code while the visitor is inside', (tester) async {
      await openSheet(tester, insideJson(), canManage: true);
      expect(find.text('Exit Code'), findsOneWidget);
      expect(find.text('Create Exit Code'), findsOneWidget);
    });

    testWidgets('a working exit code is shown with a share button', (tester) async {
      await openSheet(tester, insideJson(exitCode: '4829173', until: DateTime.now().add(const Duration(hours: 2))), canManage: true);
      expect(find.text('4829173'), findsOneWidget);
      expect(find.text('Share Exit Code'), findsOneWidget);
      expect(find.text('Make a new exit code'), findsOneWidget);
    });

    testWidgets('the gate officer never sees an exit code section', (tester) async {
      await openSheet(tester, insideJson(exitCode: '4829173', until: DateTime.now().add(const Duration(hours: 2))), canManage: false);
      expect(find.text('Exit Code'), findsNothing);
      expect(find.text('Create Exit Code'), findsNothing);
    });
  });
}
