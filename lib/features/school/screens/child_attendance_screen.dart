import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../models/school_models.dart';

class ChildAttendanceScreen extends StatelessWidget {
  final StudentModel student;

  const ChildAttendanceScreen({
    super.key,
    required this.student,
  });

  // Mock list of days for tracking history
  List<AttendanceDay> _getMockWeeklyHistory() {
    return [
      AttendanceDay(
        dayName: 'Monday',
        date: 'Aug 24, 2026',
        status: student.status, // Uses current real-time state for today
        checkIn: student.checkInTime ?? (student.status == 'Absent' ? null : '7:42 AM'),
        checkOut: student.checkOutTime ?? (student.status == 'Absent' ? null : '3:30 PM'),
      ),
      const AttendanceDay(
        dayName: 'Friday',
        date: 'Aug 21, 2026',
        status: 'Present',
        checkIn: '7:38 AM',
        checkOut: '3:35 PM',
      ),
      const AttendanceDay(
        dayName: 'Thursday',
        date: 'Aug 20, 2026',
        status: 'Present',
        checkIn: '7:51 AM',
        checkOut: '3:30 PM',
      ),
      const AttendanceDay(
        dayName: 'Wednesday',
        date: 'Aug 19, 2026',
        status: 'Absent',
      ),
      const AttendanceDay(
        dayName: 'Tuesday',
        date: 'Aug 18, 2026',
        status: 'Present',
        checkIn: '7:40 AM',
        checkOut: '3:40 PM',
      ),
    ];
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Present':
        return AppColors.success;
      case 'Late':
        return AppColors.primaryGold;
      case 'Absent':
        return AppColors.error;
      default:
        return AppColors.textMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    final history = _getMockWeeklyHistory();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Attendance Logs'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),

              // Child profile header
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    children: [
                      // Avatar
                      Container(
                        height: 64,
                        width: 64,
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.border, width: 1.5),
                        ),
                        child: const Icon(
                          Icons.child_care_rounded,
                          color: AppColors.primaryGold,
                          size: 38,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Name
                      Text(
                        student.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        student.className,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Divider(color: AppColors.border),
                      const SizedBox(height: 8),

                      // Metric details
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Column(
                            children: [
                              const Text(
                                'TERM RATE',
                                style: TextStyle(fontSize: 10, color: AppColors.textMuted, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.success.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  '94%',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.success,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Column(
                            children: [
                              const Text(
                                'TOTAL DAYS',
                                style: TextStyle(fontSize: 10, color: AppColors.textMuted, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '18 / 19',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary.withValues(alpha: 0.9),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // Calendar log header
              const Text(
                'ATTENDANCE HISTORY TRACKER',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 12),

              // History list
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: history.length,
                itemBuilder: (context, index) {
                  final day = history[index];
                  final statusCol = _getStatusColor(day.status);
                  final isAbsent = day.status == 'Absent';

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          // Left day block
                          Container(
                            width: 60,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  day.dayName.substring(0, 3).toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  day.date.split(',').first.split(' ').last,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),

                          // Center timeline details
                          Expanded(
                            child: isAbsent
                                ? const Text(
                                    'No gate logs recorded.',
                                    style: TextStyle(
                                      color: AppColors.error,
                                      fontSize: 12,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  )
                                : Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'In: ${day.checkIn ?? 'N/A'}',
                                        style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Out: ${day.checkOut ?? 'N/A'}',
                                        style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
                                      ),
                                    ],
                                  ),
                          ),
                          const SizedBox(width: 8),

                          // Right status Pill
                          StatusBadge.custom(text: day.status, color: statusCol),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class AttendanceDay {
  final String dayName;
  final String date;
  final String status;
  final String? checkIn;
  final String? checkOut;

  const AttendanceDay({
    required this.dayName,
    required this.date,
    required this.status,
    this.checkIn,
    this.checkOut,
  });
}
