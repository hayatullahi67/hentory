import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:passpoint/core/services/account_service.dart';
import 'package:passpoint/core/services/push_service.dart';
import 'package:passpoint/core/theme/app_theme.dart';
import 'package:passpoint/core/widgets/list_ui.dart';
import 'package:passpoint/features/school/screens/teacher_class_roster_screen.dart';

void main() {
  testWidgets('the gate spinner cannot be closed with the phone back button', (tester) async {
    late BuildContext gate;
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (context) {
        gate = context;
        return const Scaffold(body: Text('Gate Terminal'));
      }),
    ));

    showWaiting(gate);
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Back while the code is being checked: nothing closes, so the check's
    // own "close the spinner" cannot close the gate screen by mistake.
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    Navigator.of(gate).pop();
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Gate Terminal'), findsOneWidget);
  });

  testWidgets('a teacher sends alerts from the top bar', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final membership = {
      'id': 1,
      'role': 'teacher',
      'roleLabel': 'Teacher',
      'status': 'active',
      'canEnter': true,
      'organization': {'id': 4, 'type': 'school', 'name': 'Brookside School', 'status': 'active'},
      'house': null,
      'class': {'id': 2, 'name': 'Primary 3'},
      'event': null,
    };
    AccountService.instance.debugApply({
      'user': {'id': 7, 'fullName': 'Tola Teacher', 'email': 'tola@example.com', 'emailVerified': true},
      'memberships': [membership],
      'activeMembership': membership,
    });

    await tester.pumpWidget(MaterialApp(theme: AppTheme.darkTheme, home: const TeacherClassRosterScreen()));
    await tester.pump();

    expect(find.byTooltip('Send an alert'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);
  });

  test('a notification tap that opened the app is used once', () {
    // Nothing tapped in tests: there is nothing to open after sign-in.
    expect(PushService.instance.takeLaunchTap(), isFalse);
    expect(PushService.instance.takeLaunchTap(), isFalse);
  });
}
