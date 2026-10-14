import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:passpoint/core/constants/enums.dart';
import 'package:passpoint/core/theme/app_theme.dart';
import 'package:passpoint/core/widgets/widgets.dart';
import 'package:passpoint/features/auth/register_screen.dart';
import 'package:passpoint/features/estate/models/estate_models.dart';
import 'package:passpoint/features/estate/screens/estate_admin_dashboard_screen.dart';
import 'package:passpoint/features/estate/screens/resident_dashboard_screen.dart';
import 'package:passpoint/core/services/account_service.dart';
import 'package:passpoint/features/school/models/school_models.dart';

void main() {
  Widget createWidgetUnderTest({UserRole role = UserRole.resident}) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: RegisterScreen(selectedRole: role),
    );
  }

  testWidgets('Step 1 renders clean header, organization dropdown, credentials, and Continue button', (WidgetTester tester) async {
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    // Verify clean header
    expect(find.text('Create your account'), findsOneWidget);
    expect(find.text('Step 1 of 2'), findsOneWidget);

    // Verify Organization Type dropdown label and selected initial value
    expect(find.text('Organization Type'), findsOneWidget);
    expect(find.text('Estate'), findsOneWidget);

    // Verify credential inputs
    expect(find.text('Full Name'), findsOneWidget);
    expect(find.text('Email Address'), findsOneWidget);
    expect(find.text('Phone Number'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Confirm Password'), findsOneWidget);

    // Continue button is present
    expect(find.text('Continue'), findsOneWidget);

    // Role-specific fields should NOT be present on Step 1
    expect(find.text('Select your role'), findsNothing);
    expect(find.text('Select Estate'), findsNothing);
  });

  testWidgets('Continue button validates Step 1 fields before proceeding', (WidgetTester tester) async {
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    // Tap Continue with empty inputs
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Expect validation errors
    expect(find.text('Please enter your full name'), findsOneWidget);
    expect(find.text('Please enter your email address'), findsOneWidget);
    expect(find.text('Please enter your phone number'), findsOneWidget);

    // Should remain on Step 1
    expect(find.text('Create your account'), findsOneWidget);
  });

  testWidgets('Completing Step 1 and Step 2 navigates directly to Dashboard (no pending approval screen)', (WidgetTester tester) async {
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    // Fill valid Step 1 inputs
    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(5));

    await tester.enterText(fields.at(0), 'Jane Resident');
    await tester.enterText(fields.at(1), 'jane@estate.com');
    await tester.enterText(fields.at(2), '+2348012345678');
    await tester.enterText(fields.at(3), 'password123');
    await tester.enterText(fields.at(4), 'password123');
    await tester.pumpAndSettle();

    // Tap Continue
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Verify transition to Step 2
    expect(find.text('Select your role'), findsOneWidget);
    expect(find.text('Step 2 of 2'), findsOneWidget);

    // Verify Estate role dropdown
    expect(find.text('Select Role in Estate'), findsOneWidget);
    expect(find.text('Estate Resident'), findsOneWidget);

    // Resident fields are shown
    expect(find.text('Select Estate'), findsOneWidget);

    // Tap the first TextFormField in Step 2 to open estate modal
    final step2Fields = find.byType(TextFormField);
    await tester.tap(step2Fields.at(0));
    await tester.pumpAndSettle();

    // Select estate from bottom sheet
    await tester.tap(find.text('Greenwood Heights Estate'));
    await tester.pumpAndSettle();

    // Street and house are picked from the admin-uploaded lists, not typed
    expect(find.text('Street'), findsOneWidget);
    await tester.tap(step2Fields.at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Block B'));
    await tester.pumpAndSettle();

    await tester.tap(step2Fields.at(2));
    await tester.pumpAndSettle();
    expect(find.text('House 02'), findsNothing); // Block A house is not offered
    await tester.tap(find.text('House 24'));
    await tester.pumpAndSettle();

    // Tap Complete Registration
    await tester.tap(find.text('Complete Registration'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    // DIRECTLY IN RESIDENT DASHBOARD! No pending approval screen!
    expect(find.byType(ResidentDashboardScreen), findsOneWidget);
    expect(find.text('Pending Approval'), findsNothing);
  });

  testWidgets('Selecting School via dropdown in Step 1 shows School roles on Step 2 without Portal Link', (WidgetTester tester) async {
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    // Open Organization Type dropdown and select School
    await tester.tap(find.text('Estate'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('School').last);
    await tester.pumpAndSettle();

    // Fill valid Step 1 inputs
    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(5));

    await tester.enterText(fields.at(0), 'Mr. David');
    await tester.enterText(fields.at(1), 'david@school.com');
    await tester.enterText(fields.at(2), '+2348098765432');
    await tester.enterText(fields.at(3), 'password123');
    await tester.enterText(fields.at(4), 'password123');
    await tester.pumpAndSettle();

    // Tap Continue
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Step 2 shows School role dropdown
    expect(find.text('Select your role'), findsOneWidget);
    expect(find.text('Select Role in School'), findsOneWidget);
    expect(find.text('School Admin'), findsOneWidget);

    // Open Role dropdown to verify options
    await tester.tap(find.text('School Admin'));
    await tester.pumpAndSettle();

    // Verify School roles in dropdown
    expect(find.text('Teacher'), findsOneWidget);
    expect(find.text('School Security'), findsOneWidget);

    // Ensure Parent / School Portal Linking is absent
    expect(find.text('Parent'), findsNothing);
    expect(find.text('SCHOOL PORTAL LINKING'), findsNothing);

    // Select Teacher role from dropdown
    await tester.tap(find.text('Teacher').last);
    await tester.pumpAndSettle();

    // Teacher placement fields appear
    expect(find.text('Select Assigned School'), findsOneWidget);
    expect(find.text('Assigned Class / Grade'), findsOneWidget);
  });

  testWidgets('ResidentDashboardScreen renders PasspointBottomNavBar with 5 tabs and switches views', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const ResidentDashboardScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify initial Home tab is visible
    expect(find.text('Resident Portal'), findsOneWidget);
    expect(find.text('Good morning, Ola 👋'), findsOneWidget);
    expect(find.text('RECENT PASSES'), findsOneWidget);

    // Verify PasspointBottomNavBar tabs exist
    final navBarFinder = find.byType(PasspointBottomNavBar);
    expect(navBarFinder, findsOneWidget);

    expect(find.descendant(of: navBarFinder, matching: find.text('Home')), findsOneWidget);
    expect(find.descendant(of: navBarFinder, matching: find.text('Passes')), findsOneWidget);
    expect(find.descendant(of: navBarFinder, matching: find.text('New Pass')), findsOneWidget);
    expect(find.descendant(of: navBarFinder, matching: find.text('Activity')), findsOneWidget);
    expect(find.descendant(of: navBarFinder, matching: find.text('Profile')), findsOneWidget);

    // Tap on Passes tab in navbar
    await tester.tap(find.descendant(of: navBarFinder, matching: find.text('Passes')));
    await tester.pumpAndSettle();

    // Verify Passes tab content
    expect(find.text('Visitor Passes'), findsOneWidget);
    expect(find.text('Search visitor name, PIN code...'), findsOneWidget);

    // Tap on New Pass tab in navbar
    await tester.tap(find.descendant(of: navBarFinder, matching: find.text('New Pass')));
    await tester.pumpAndSettle();

    // Verify New Pass tab form content
    expect(find.text('Invite New Visitor'), findsOneWidget);
    expect(find.text('Generate Gate Access Pass'), findsOneWidget);

    // Phone is optional and the code has a time window
    expect(find.text('Visitor Phone Number (Optional)'), findsOneWidget);
    expect(find.text('Valid From'), findsOneWidget);
    expect(find.text('Valid Until'), findsOneWidget);

    // Tap on Profile tab in navbar
    await tester.tap(find.descendant(of: navBarFinder, matching: find.text('Profile')));
    await tester.pumpAndSettle();

    // Verify Profile content
    expect(find.text('My Profile'), findsOneWidget);
    expect(find.text('Verified Resident'), findsOneWidget);
    expect(find.text('Sign Out of Account'), findsOneWidget);
    expect(find.text('Multiple Accounts'), findsOneWidget);
  });

  test('AccountService manages mock accounts and switches active session cleanly', () {
    final accountService = AccountService.instance;
    final accounts = accountService.savedAccounts;

    // Check we have mock accounts covering essential roles
    expect(accounts.length, greaterThanOrEqualTo(7));
    expect(accounts.any((a) => a.role == UserRole.resident), isTrue);
    expect(accounts.any((a) => a.role == UserRole.estateAdmin), isTrue);
    expect(accounts.any((a) => a.role == UserRole.parent), isTrue);
    expect(accounts.any((a) => a.role == UserRole.teacher), isTrue);
    expect(accounts.any((a) => a.role == UserRole.eventOrganizer), isTrue);
    expect(accounts.any((a) => a.role == UserRole.superAdmin), isTrue);

    // Test switching account
    final initialId = accountService.currentAccount.id;
    final targetAccount = accounts.firstWhere((a) => a.id != initialId);
    
    accountService.switchAccount(targetAccount.id);
    expect(accountService.currentAccount.id, equals(targetAccount.id));
    expect(accountService.currentAccount.fullName, equals(targetAccount.fullName));

    // Switch back to initial
    accountService.switchAccount(initialId);
    expect(accountService.currentAccount.id, equals(initialId));
  });

  test('EstateService only admits a visitor code inside its time window and logs issuer and officer', () {
    final service = EstateService.instance;
    final start = DateTime(2026, 10, 4, 9);
    final end = DateTime(2026, 10, 4, 15);

    VisitorPassModel issue(String visitor) => service.issuePass(
          visitorName: visitor,
          phone: '',
          hostName: 'Ola Oladimeji',
          houseAddress: 'Block B, House 24',
          purpose: 'Personal',
          createdBy: 'Sarah Jenkins',
          createdByRole: 'Estate Admin',
          validFrom: start,
          validTo: end,
        );

    final pass = issue('Window Guest');
    expect(pass.phone, isEmpty);
    expect(pass.validUntil, '2026-10-04 • 9:00 AM - 3:00 PM');

    // Too early: refused, pass stays usable
    expect(
      service.admitVisitor(pass.id, officer: 'Officer Test', now: DateTime(2026, 10, 4, 8, 30)),
      GateCheckResult.notYetValid,
    );
    expect(service.logs.first.isDenied, isTrue);

    // Inside the window: admitted, with issuer and gate officer recorded
    expect(
      service.admitVisitor(pass.id, officer: 'Officer Test', now: DateTime(2026, 10, 4, 10)),
      GateCheckResult.admitted,
    );
    final entry = service.logs.first;
    expect(entry.actionType, 'Entry');
    expect(entry.isDenied, isFalse);
    expect(entry.createdBy, 'Sarah Jenkins (Estate Admin)');
    expect(entry.securityOfficer, 'Officer Test');
    expect(entry.tokenCode, pass.tokenCode);

    // Same code cannot be used twice
    expect(
      service.admitByCode(pass.tokenCode, officer: 'Officer Test', now: DateTime(2026, 10, 4, 11)),
      GateCheckResult.alreadyUsed,
    );

    // After the window: refused and marked expired
    final latePass = issue('Late Guest');
    expect(
      service.admitByCode(latePass.tokenCode, officer: 'Officer Test', now: DateTime(2026, 10, 4, 15, 1)),
      GateCheckResult.expired,
    );
    expect(service.passes.firstWhere((p) => p.id == latePass.id).status, AccountStatus.suspended);

    expect(service.admitByCode('NOPE00', officer: 'Officer Test'), GateCheckResult.invalid);
  });

  test('EstateService tracks admin-uploaded streets and houses', () {
    final service = EstateService.instance;

    expect(service.streets, contains('Block B'));
    expect(service.housesOn('Block B').map((h) => h.houseNumber), contains('House 24'));

    final streetsBefore = service.streets.length;
    final housesBefore = service.houses.length;

    // New street with two houses; blanks and duplicates are skipped
    expect(service.addHouses('Test Close', ['House 1', ' House 2 ', '', 'house 1']), 2);
    expect(service.streets.length, streetsBefore + 1);
    expect(service.houses.length, housesBefore + 2);
    expect(service.addStreet('test close'), isFalse);

    // A house counts as occupied once an active resident lives there
    final occupiedBefore = service.occupiedHouseCount;
    final usersBefore = service.userCount;
    service.addResident(const ResidentModel(
      id: 'res_test',
      fullName: 'Test Resident',
      email: 'test@estate.com',
      phone: '+2348000000000',
      block: 'Test Close',
      houseNumber: 'House 1',
      status: AccountStatus.active,
    ));
    expect(service.occupiedHouseCount, occupiedBefore + 1);
    expect(service.userCount, usersBefore + 1);
  });

  testWidgets('Estate admin overview shows users, streets, houses and gate entries with admin actions', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const EstateAdminDashboardScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('USERS'), findsOneWidget);
    expect(find.text('STREETS'), findsOneWidget);
    expect(find.text('HOUSES'), findsOneWidget);
    expect(find.text('GATE ENTRIES'), findsOneWidget);
    expect(find.text('Issue Code'), findsOneWidget);
    expect(find.text('Create User'), findsWidgets);

    // The Gate Entries box opens the full log with issuer and gate officer
    await tester.tap(find.text('GATE ENTRIES'));
    await tester.pumpAndSettle();
    expect(find.text('Gate Access Logs'), findsOneWidget);
    expect(find.text('Created by'), findsWidgets);
    expect(find.text('Approved by'), findsWidgets);
  });

  testWidgets('Estate admin reviews pending registrations on the dedicated Approvals page', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const EstateAdminDashboardScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // The queue no longer sits on the overview; it has its own footer tab
    expect(find.text('PENDING RESIDENT REGISTRATIONS'), findsNothing);
    expect(find.text('Approve'), findsNothing);

    final navBar = find.byType(PasspointBottomNavBar);
    await tester.tap(find.descendant(of: navBar, matching: find.text('Approvals')));
    await tester.pumpAndSettle();

    expect(find.text('Registration Approvals'), findsOneWidget);
    expect(find.text('Chioma Nwachukwu'), findsOneWidget);

    final service = EstateService.instance;
    final pendingBefore = service.residents.where((r) => r.status == AccountStatus.pending).length;

    await tester.tap(find.text('Approve').first);
    await tester.pumpAndSettle();
    expect(
      service.residents.where((r) => r.status == AccountStatus.pending).length,
      pendingBefore - 1,
    );

    // Rejecting asks for confirmation first
    await tester.tap(find.text('Reject').first);
    await tester.pumpAndSettle();
    expect(find.text('Reject Registration'), findsOneWidget);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Reject'));
    await tester.pumpAndSettle();
    expect(
      service.residents.where((r) => r.status == AccountStatus.pending).length,
      pendingBefore - 2,
    );
  });

  test('SchoolService manages classes and supports bulk class additions', () {
    final schoolService = SchoolService.instance;
    final initialClasses = schoolService.classes;

    // Default seeded classes for Apex Academy (Primary 1-6, JSS 1-3)
    expect(initialClasses.length, greaterThanOrEqualTo(9));
    expect(initialClasses.any((c) => c.name == 'Primary 1'), isTrue);
    expect(initialClasses.any((c) => c.name == 'JSS 3'), isTrue);

    // Test bulk addition
    final countBefore = schoolService.classes.length;
    schoolService.addClassesBulk(['SSS 1 Test', 'SSS 2 Test'], level: 'Senior Secondary');
    expect(schoolService.classes.length, equals(countBefore + 2));
    expect(schoolService.classes.any((c) => c.name == 'SSS 1 Test'), isTrue);
    expect(schoolService.classes.any((c) => c.name == 'SSS 2 Test'), isTrue);

    // Clean up
    final sss1 = schoolService.classes.firstWhere((c) => c.name == 'SSS 1 Test');
    final sss2 = schoolService.classes.firstWhere((c) => c.name == 'SSS 2 Test');
    schoolService.deleteClass(sss1.id);
    schoolService.deleteClass(sss2.id);
  });

  testWidgets('AccountSwitcherSheet renders modal with active account and other mock accounts', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => AccountSwitcherSheet.show(context),
              child: const Text('Open Switcher'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tap button to open AccountSwitcherSheet
    await tester.tap(find.text('Open Switcher'));
    await tester.pumpAndSettle();

    // Sheet shows header
    expect(find.text('Switch Account'), findsOneWidget);
    expect(find.text('OTHER LOGGED-IN ACCOUNTS'), findsOneWidget);
    expect(find.text('Log into Another Account'), findsOneWidget);

    // Active account has ACTIVE label
    expect(find.text('ACTIVE'), findsOneWidget);
  });
}

