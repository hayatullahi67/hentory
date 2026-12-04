import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:passpoint/core/models/paged.dart';
import 'package:passpoint/core/theme/app_colors.dart';
import 'package:passpoint/core/theme/app_theme.dart';
import 'package:passpoint/core/widgets/stats_charts.dart';
import 'package:passpoint/features/estate/data/estate_models.dart';
import 'package:passpoint/features/school/data/school_models.dart';

SchoolGateLogEntry _schoolLog({
  required int id,
  required DateTime time,
  required String action,
  required String result,
  required String studentName,
  required String className,
}) {
  return SchoolGateLogEntry(
    id: id,
    time: time,
    action: action,
    result: result,
    code: '33460$id',
    studentName: studentName,
    className: className,
    officerName: 'Officer Musa',
  );
}

GateLogEntry _estateLog({
  required int id,
  required DateTime time,
  required String action,
  required String result,
  required String visitorName,
}) {
  return GateLogEntry(
    id: id,
    time: time,
    action: action,
    result: result,
    code: '88210$id',
    visitorName: visitorName,
    houseLabel: 'House $id, Palm Street',
    officerName: 'Officer Bola',
  );
}

void main() {
  testWidgets('StatsBarChartCard renders title, total badge, bars and percentage legend', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: const Scaffold(
          body: Padding(
            padding: EdgeInsets.all(16),
            child: StatsBarChartCard(
              title: 'Today\'s Attendance',
              subtitle: '10 enrolled students',
              bars: [
                BarDatum(label: 'Present', value: 6, color: AppColors.success),
                BarDatum(label: 'Late', value: 2, color: AppColors.pending),
                BarDatum(label: 'Absent', value: 2, color: AppColors.error),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Today\'s Attendance'), findsOneWidget);
    expect(find.text('10 total'), findsOneWidget);
    expect(find.text('Present'), findsOneWidget);
    expect(find.text('Late'), findsOneWidget);
    expect(find.text('Absent'), findsOneWidget);
    expect(find.text(' (60%)'), findsOneWidget);
    expect(find.text(' (20%)'), findsNWidgets(2));
  });

  testWidgets('DatedActivityChartCard filters multi-parent school attendance across Day, Week, Month and Year', (tester) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 8, 15);
    final earlierThisYear = DateTime(now.year, 1, 15, 8, 10);

    // Simulates multiple students from different parents across different classes & dates.
    final logs = <SchoolGateLogEntry>[
      // Today: 3 arrivals (different parents/classes), 1 release, 1 refused pickup
      _schoolLog(id: 1, time: today, action: 'arrival', result: 'success', studentName: 'Adaeze Okafor', className: 'Primary 1'),
      _schoolLog(id: 2, time: today.add(const Duration(minutes: 5)), action: 'arrival', result: 'success', studentName: 'Tunde Bello', className: 'Primary 2'),
      _schoolLog(id: 3, time: today.add(const Duration(minutes: 10)), action: 'arrival', result: 'success', studentName: 'Chidi Eze', className: 'JSS 1'),
      _schoolLog(id: 4, time: today.add(const Duration(hours: 6)), action: 'release', result: 'success', studentName: 'Adaeze Okafor', className: 'Primary 1'),
      _schoolLog(id: 5, time: today.add(const Duration(hours: 6, minutes: 10)), action: 'release', result: 'denied', studentName: 'Tunde Bello', className: 'Primary 2'),
      // Earlier this year: 2 more arrivals + 1 more release
      _schoolLog(id: 6, time: earlierThisYear, action: 'arrival', result: 'success', studentName: 'Zainab Yusuf', className: 'Primary 1'),
      _schoolLog(id: 7, time: earlierThisYear.add(const Duration(minutes: 12)), action: 'arrival', result: 'success', studentName: 'Samuel Ade', className: 'JSS 1'),
      _schoolLog(id: 8, time: earlierThisYear.add(const Duration(hours: 5)), action: 'release', result: 'success', studentName: 'Zainab Yusuf', className: 'Primary 1'),
    ];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: DatedActivityChartCard<SchoolGateLogEntry>(
              title: 'Gate Activity Statistics',
              load: (_) async => Paged(items: logs, total: logs.length, page: 1, pageSize: 20),
              timeOf: (l) => l.time,
              buildBars: (items) => [
                BarDatum(label: 'Arrivals', value: items.where((l) => !l.isDenied && !l.isRelease).length, color: AppColors.success),
                BarDatum(label: 'Releases', value: items.where((l) => !l.isDenied && l.isRelease).length, color: AppColors.pending),
                BarDatum(label: 'Refused', value: items.where((l) => l.isDenied).length, color: AppColors.error),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Default period is Day (Today): 5 total (3 arrivals = 60%, 1 release = 20%, 1 refused = 20%).
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('5 total'), findsOneWidget);
    expect(find.text(' (60%)'), findsOneWidget);
    expect(find.text(' (20%)'), findsNWidgets(2));

    // Switch to Year: all 8 logs (5 arrivals, 2 releases, 1 refused).
    await tester.tap(find.text('Year'));
    await tester.pumpAndSettle();
    expect(find.text('This year'), findsOneWidget);
    expect(find.text('8 total'), findsOneWidget);
    expect(find.text(' (63%)'), findsOneWidget); // 5/8 = 62.5 -> 63%
    expect(find.text(' (25%)'), findsOneWidget); // 2/8 = 25%
    expect(find.text(' (13%)'), findsOneWidget); // 1/8 = 12.5 -> 13%
  });

  testWidgets('DatedActivityChartCard filters estate entries, exits and refusals accurately', (tester) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 10, 0);
    final logs = <GateLogEntry>[
      _estateLog(id: 1, time: today, action: 'entry', result: 'success', visitorName: 'Visitor One'),
      _estateLog(id: 2, time: today.add(const Duration(minutes: 15)), action: 'entry', result: 'success', visitorName: 'Visitor Two'),
      _estateLog(id: 3, time: today.add(const Duration(hours: 1)), action: 'exit', result: 'success', visitorName: 'Visitor One'),
      _estateLog(id: 4, time: today.add(const Duration(hours: 2)), action: 'entry', result: 'denied', visitorName: 'Uninvited Guest'),
    ];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: DatedActivityChartCard<GateLogEntry>(
              title: 'Gate Activity Statistics',
              load: (_) async => Paged(items: logs, total: logs.length, page: 1, pageSize: 20),
              timeOf: (l) => l.time,
              buildBars: (items) => [
                BarDatum(label: 'Entries', value: items.where((l) => !l.isDenied && !l.isExit).length, color: AppColors.success),
                BarDatum(label: 'Exits', value: items.where((l) => !l.isDenied && l.isExit).length, color: AppColors.pending),
                BarDatum(label: 'Refused', value: items.where((l) => l.isDenied).length, color: AppColors.error),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('4 total'), findsOneWidget);
    expect(find.text(' (50%)'), findsOneWidget); // 2 entries
    expect(find.text(' (25%)'), findsNWidgets(2)); // 1 exit, 1 refused
  });
}
