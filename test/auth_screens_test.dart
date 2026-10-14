import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:passpoint/core/theme/app_theme.dart';
import 'package:passpoint/features/auth/login_screen.dart';
import 'package:passpoint/features/auth/register_screen.dart';

Widget app(Widget home) => MaterialApp(theme: AppTheme.darkTheme, home: home);

Future<void> fillStep1(WidgetTester tester, {String phone = ''}) async {
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.at(0), 'Jane Resident');
  await tester.enterText(fields.at(1), 'jane@estate.com');
  await tester.enterText(fields.at(2), phone);
  await tester.enterText(fields.at(3), 'a long passphrase');
  await tester.enterText(fields.at(4), 'a long passphrase');
  await tester.tap(find.text('Continue'));
  await tester.pumpAndSettle();
}

Future<void> chooseRole(WidgetTester tester, String current, String role) async {
  await tester.tap(find.text(current).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(role).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('login asks only for email or phone and password, with no role dropdown', (tester) async {
    await tester.pumpWidget(app(const LoginScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Email Address or Phone Number'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Forgot Password?'), findsOneWidget);
    expect(find.text('Select Role for Testing / Demo'), findsNothing);
    expect(find.byType(DropdownButton<Object>), findsNothing);

    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter your email or phone number'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);
  });

  testWidgets('sign-up step 1 has the personal details, and the phone is optional', (tester) async {
    await tester.pumpWidget(app(const RegisterScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Create your account'), findsOneWidget);
    expect(find.text('Step 1 of 2'), findsOneWidget);
    expect(find.text('Phone Number (optional)'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter your full name'), findsOneWidget);
    expect(find.text('Please enter your email address'), findsOneWidget);
    expect(find.text('Please choose a password'), findsOneWidget);

    await fillStep1(tester);
    expect(find.text('Step 2 of 2'), findsOneWidget);
  });

  testWidgets('a short password is refused before anything is sent', (tester) async {
    await tester.pumpWidget(app(const RegisterScreen()));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Jane Resident');
    await tester.enterText(fields.at(1), 'jane@estate.com');
    await tester.enterText(fields.at(3), 'short');
    await tester.enterText(fields.at(4), 'short');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Password must be at least 8 characters'), findsOneWidget);
  });

  testWidgets('a resident picks the estate, street and house from lists', (tester) async {
    await tester.pumpWidget(app(const RegisterScreen()));
    await tester.pumpAndSettle();
    await fillStep1(tester);

    expect(find.text('Estate Resident'), findsOneWidget);
    expect(find.text('Select Estate'), findsOneWidget);
    expect(find.text('Street'), findsOneWidget);
    expect(find.text('House / Unit'), findsOneWidget);

    // Nothing picked yet: the form refuses to send.
    await tester.tap(find.text('Complete Registration'));
    await tester.pumpAndSettle();
    expect(find.text('Estate selection is required'), findsOneWidget);
    expect(find.text('Street is required'), findsOneWidget);
    expect(find.text('House is required'), findsOneWidget);
  });

  testWidgets('estate security only picks the estate; there is no guard ID', (tester) async {
    await tester.pumpWidget(app(const RegisterScreen()));
    await tester.pumpAndSettle();
    await fillStep1(tester);
    await chooseRole(tester, 'Estate Resident', 'Estate Security');

    expect(find.text('Select Estate'), findsOneWidget);
    expect(find.textContaining('Guard ID'), findsNothing);
    expect(find.text('Your full name from step 1 is shown on every gate decision you make.'), findsOneWidget);
  });

  testWidgets('school roles include Parent, and a teacher picks a school and class', (tester) async {
    await tester.pumpWidget(app(const RegisterScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Estate'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('School').last);
    await tester.pumpAndSettle();
    await fillStep1(tester);

    expect(find.text('Select Role in School'), findsOneWidget);
    await tester.tap(find.text('School Admin').last);
    await tester.pumpAndSettle();
    expect(find.text('Teacher'), findsWidgets);
    expect(find.text('Parent'), findsWidgets);
    expect(find.text('School Security'), findsWidgets);
    await tester.tap(find.text('Teacher').last);
    await tester.pumpAndSettle();

    expect(find.text('Select School'), findsOneWidget);
    expect(find.text('Your Class'), findsOneWidget);
  });

  testWidgets('a school admin chooses the school type from a list', (tester) async {
    await tester.pumpWidget(app(const RegisterScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Estate'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('School').last);
    await tester.pumpAndSettle();
    await fillStep1(tester);

    expect(find.text('School Name'), findsOneWidget);
    expect(find.text('School Type'), findsOneWidget);
    await tester.tap(find.text('School Type'));
    await tester.pumpAndSettle();
    expect(find.text('Nursery').last, findsOneWidget);
    expect(find.text('Secondary').last, findsOneWidget);
  });
}
