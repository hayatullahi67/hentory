import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:passpoint/core/models/paged.dart';
import 'package:passpoint/core/theme/app_theme.dart';
import 'package:passpoint/core/widgets/period_log_view.dart';

void main() {
  test('LogPeriod boundaries include and exclude timestamps accurately', () {
    // Wednesday, 18 Nov 2026 at 14:30 local time.
    final now = DateTime(2026, 11, 18, 14, 30);

    expect(LogPeriod.day.includes(DateTime(2026, 11, 18, 0, 1), now), isTrue);
    expect(LogPeriod.day.includes(DateTime(2026, 11, 17, 23, 59), now), isFalse);

    // Monday of the same week is 16 Nov 2026.
    expect(LogPeriod.week.includes(DateTime(2026, 11, 16, 8, 0), now), isTrue);
    expect(LogPeriod.week.includes(DateTime(2026, 11, 15, 23, 59), now), isFalse);

    expect(LogPeriod.month.includes(DateTime(2026, 11, 1, 0, 0), now), isTrue);
    expect(LogPeriod.month.includes(DateTime(2026, 10, 31, 23, 59), now), isFalse);

    expect(LogPeriod.year.includes(DateTime(2026, 1, 1, 0, 0), now), isTrue);
    expect(LogPeriod.year.includes(DateTime(2025, 12, 31, 23, 59), now), isFalse);
  });

  testWidgets('PeriodLogView switches between Day, Week, Month and Year', (tester) async {
    final now = DateTime.now();
    final entries = [
      (label: 'Today entry', time: now),
      (label: 'Earlier this year', time: DateTime(now.year, 1, 2)),
    ];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: PeriodLogView<({String label, DateTime time})>(
            load: (_) async => Paged(items: entries, total: entries.length, page: 1, pageSize: 20),
            timeOf: (e) => e.time,
            itemBuilder: (_, e) => ListTile(title: Text(e.label)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Today entry'), findsOneWidget);
    expect(find.text('Day'), findsOneWidget);
    expect(find.text('Week'), findsOneWidget);
    expect(find.text('Month'), findsOneWidget);
    expect(find.text('Year'), findsOneWidget);

    await tester.tap(find.text('Year'));
    await tester.pumpAndSettle();
    expect(find.text('Today entry'), findsOneWidget);
    expect(find.text('Earlier this year'), findsOneWidget);
  });
}
