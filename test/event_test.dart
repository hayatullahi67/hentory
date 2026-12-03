import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:passpoint/core/services/account_service.dart';
import 'package:passpoint/core/theme/app_theme.dart';
import 'package:passpoint/features/event/data/event_models.dart';
import 'package:passpoint/features/event/screens/event_form_screen.dart';
import 'package:passpoint/features/event/screens/event_organizer_dashboard_screen.dart';
import 'package:passpoint/features/event/screens/event_security_dashboard_screen.dart';

Map<String, dynamic> eventJson({String status = 'active'}) => {
      'id': 7,
      'title': 'Ola & Chioma Wedding Gala',
      'type': 'wedding',
      'startsAt': '2026-12-18T16:00:00.000Z',
      'venue': 'Eko Hotel, Victoria Island',
      'capacity': 300,
      'status': status,
      'createdAt': '2026-10-01T08:00:00.000Z',
      'stats': {
        'capacity': 300,
        'invitations': 3,
        'invitedPeople': 8,
        'checkedInInvitations': 1,
        'checkedInPeople': 2,
        'expectedInvitations': 2,
        'expectedPeople': 6,
        'spacesLeft': 292,
        'cancelledInvitations': 0,
      },
    };

Map<String, dynamic> invitationJson({String status = 'invited'}) => {
      'id': 11,
      'code': 'GUEST2',
      'qrData': 'PP1.i.6.GUEST2.0123456789abcdef',
      'guestName': 'Bisi Adeyemi',
      'phone': '+2348031112222',
      'email': null,
      'guestsAllowed': 2,
      'tableAssignment': 'VIP-A',
      'category': 'vip',
      'notes': null,
      'status': status,
      'checkedInAt': null,
      'checkedInBy': null,
      'event': {'id': 7, 'title': 'Ola & Chioma Wedding Gala', 'startsAt': '2026-12-18T16:00:00.000Z', 'venue': 'Eko Hotel', 'status': 'active'},
      'createdAt': '2026-10-01T08:00:00.000Z',
    };

void signInAs(String role) {
  final membership = {
    'id': 1,
    'role': role,
    'roleLabel': role,
    'status': 'active',
    'canEnter': true,
    'organization': {'id': 6, 'type': 'event', 'name': 'Lagos Tech Summit 2026', 'status': 'active'},
    'house': null,
    'class': null,
    'event': null,
  };
  AccountService.instance.debugApply({
    'user': {'id': 7, 'fullName': 'Demo Organiser', 'email': 'org@example.com', 'emailVerified': true},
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
  group('reading event data from the backend', () {
    test('an event with its head counts', () {
      final event = PlannedEvent.fromJson(eventJson());
      expect(event.typeLabel, 'Wedding');
      expect(event.isActive, isTrue);
      expect(event.stats.invitedPeople, 8);
      expect(event.stats.arrivalRate, closeTo(0.25, 0.001));
      expect(PlannedEvent.fromJson(eventJson(status: 'cancelled')).isActive, isFalse);
    });

    test('an invitation and the message sent to the guest', () {
      final invitation = Invitation.fromJson(invitationJson());
      expect(invitation.categoryLabel, 'VIP');
      expect(invitation.partyLabel, 'Admits 3 (guest + 2)');
      expect(invitation.eventTitle, 'Ola & Chioma Wedding Gala');
      final text = invitation.shareText();
      expect(text, contains('Your one-time Hentory code :GUEST2'));
      expect(text, contains('Table: VIP-A'));
      expect(text, contains('Service delivered by Hentory'));
      expect(Invitation.fromJson(invitationJson(status: 'checked_in')).statusLabel, 'Arrived');
    });

    test('a door check, a door log line and the dashboards', () {
      final lookup = DoorLookup.fromJson({
        'verdict': 'already_checked_in',
        'canCheckIn': false,
        'message': 'This invitation has already been checked in.',
        'event': eventJson(),
        'invitation': invitationJson(status: 'checked_in'),
      });
      expect(lookup.canCheckIn, isFalse);
      expect(lookup.invitation!.guestName, 'Bisi Adeyemi');

      final log = DoorLogEntry.fromJson({
        'id': 1,
        'time': '2026-12-18T17:00:00.000Z',
        'action': 'check_in',
        'result': 'denied',
        'reason': 'wrong_event',
        'code': 'GUEST2',
        'guest': {'id': 11, 'guestName': 'Bisi Adeyemi', 'guestsAllowed': 2, 'category': 'vip', 'tableAssignment': 'VIP-A'},
        'officer': {'id': 3, 'fullName': 'Officer Sam'},
      });
      expect(log.isDenied, isTrue);
      expect(log.reasonText, 'Invitation for another event');

      final organiser = EventDashboard({
        'role': 'event_organizer',
        'events': {'total': 3, 'active': 2, 'upcoming': 1},
        'securityTeam': 4,
        'pendingApprovals': 1,
        'event': {...eventJson(), 'securityAssigned': 2},
      });
      expect(organiser.upcomingEvents, 1);
      expect(organiser.event!.securityAssigned, 2);

      final door = EventDashboard({'role': 'event_security', 'assignedGate': 'Main Entrance', 'myCheckIns': 5, 'event': null});
      expect(door.event, isNull);
      expect(door.myCheckIns, 5);

      final officer = EventOfficer.fromJson({
        'id': 2,
        'status': 'active',
        'assignedGate': 'Main Entrance',
        'user': {'id': 3, 'fullName': 'Sam Okon', 'email': 'sam@example.com', 'phone': null},
        'event': {'id': 7, 'title': 'Ola & Chioma Wedding Gala'},
        'checkIns': 5,
      });
      expect(officer.eventTitle, 'Ola & Chioma Wedding Gala');
      expect(officer.initials, 'SO');
    });
  });

  group('event screens', () {
    testWidgets('the organiser has overview, events, team and settings', (tester) async {
      tallScreen(tester);
      signInAs('event_organizer');
      await tester.pumpWidget(app(const EventOrganizerDashboardScreen()));
      await tester.pump();
      for (final tab in ['Overview', 'Events', 'Team', 'Settings']) {
        expect(find.text(tab), findsWidgets);
      }
    });

    testWidgets('a new event needs a name, venue and capacity', (tester) async {
      tallScreen(tester);
      signInAs('event_organizer');
      await tester.pumpWidget(app(const EventFormScreen()));
      await tester.pump();
      await tester.tap(find.text('Create Event'));
      await tester.pump();
      expect(find.text('Enter the event name'), findsOneWidget);
      expect(find.text('Enter the venue'), findsOneWidget);
      expect(find.text('Enter how many people the venue holds'), findsOneWidget);
    });

    testWidgets('the door officer has door, guests, log and profile', (tester) async {
      tallScreen(tester);
      signInAs('event_security');
      await tester.pumpWidget(app(const EventSecurityDashboardScreen()));
      await tester.pump();
      for (final tab in ['Door', 'Guests', 'Log', 'Profile']) {
        expect(find.text(tab), findsWidgets);
      }
    });
  });
}
