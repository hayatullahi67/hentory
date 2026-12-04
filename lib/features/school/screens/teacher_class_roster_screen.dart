import 'dart:async';

import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/period_log_view.dart';
import '../../../core/widgets/widgets.dart';
import '../../notifications/notification_bell_button.dart';
import '../../profile/widgets/profile_tab.dart';
import '../data/school_api.dart';
import '../data/school_models.dart';
import '../widgets/attendance_marker.dart';
import '../widgets/school_ui.dart';
import 'school_notices_screen.dart';
import 'student_detail_screen.dart';

/// A teacher's home: today's attendance for their class, the class's
/// students, the gate record for them, and sending alerts to the school.
class TeacherClassRosterScreen extends StatefulWidget {
  const TeacherClassRosterScreen({super.key});

  @override
  State<TeacherClassRosterScreen> createState() => _TeacherClassRosterScreenState();
}

class _TeacherClassRosterScreenState extends State<TeacherClassRosterScreen> {
  static const _logFilters = {'All': (null, null), 'Arrivals': ('arrival', 'success'), 'Releases': ('release', 'success'), 'Refused': (null, 'denied')};

  int _currentIndex = 0;
  int _version = 0;
  String _logFilter = 'All';
  String _logSearch = '';
  Timer? _debounce;
  final _marker = GlobalKey<AttendanceMarkerState>();

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['Attendance', 'My Students', 'Gate Activity', 'My Profile'];
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_currentIndex]),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Send an alert',
            icon: const Icon(Icons.campaign_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SchoolNoticesScreen(canPost: true))),
          ),
          const NotificationBellButton(),
          const AccountSwitchAppBarButton(),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _currentIndex,
          children: [
            AttendanceMarker(key: _marker),
            PagedList<Student>(
              reloadKey: _version,
              header: const SectionLabel('STUDENTS IN YOUR CLASS'),
              load: (page) => SchoolApi.instance.students(page: page),
              empty: const EmptyState(
                icon: Icons.groups_outlined,
                title: 'No students yet',
                message: 'Approved students in your class appear here. If you have no class, ask your school admin to assign one.',
              ),
              itemBuilder: (context, student) => StudentTile(
                student: student,
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StudentDetailScreen(studentId: student.id))),
              ),
            ),
            PeriodLogView<SchoolGateLogEntry>(
              reloadKey: '$_logFilter|$_logSearch|$_version',
              load: (page) {
                final (action, result) = _logFilters[_logFilter]!;
                return SchoolApi.instance.logs(
                  action: action,
                  result: result,
                  search: _logSearch.isEmpty ? null : _logSearch,
                  page: page,
                );
              },
              timeOf: (log) => log.time,
              searchBar: TextField(
                decoration: const InputDecoration(
                  hintText: 'Search student name or code',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
                onChanged: (value) {
                  _debounce?.cancel();
                  _debounce = Timer(const Duration(milliseconds: 400), () {
                    if (mounted) setState(() => _logSearch = value.trim());
                  });
                },
              ),
              filterRow: FilterChips(
                labels: _logFilters.keys.toList(),
                selected: _logFilter,
                onSelected: (f) => setState(() => _logFilter = f),
              ),
              buildStats: (items) => [
                PeriodStat('In', items.where((l) => !l.isDenied && !l.isRelease).length, AppColors.success),
                PeriodStat('Out', items.where((l) => !l.isDenied && l.isRelease).length, AppColors.textSecondary),
                PeriodStat('Refused', items.where((l) => l.isDenied).length, AppColors.error),
              ],
              emptyTitle: 'Nothing recorded',
              itemBuilder: (context, log) => SchoolGateLogTile(log: log),
            ),
            ProfileTab(
              extra: [
                ProfileLinkCard(
                  icon: Icons.campaign_rounded,
                  title: 'School Alerts',
                  subtitle: 'Send an alert to everyone at the school',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SchoolNoticesScreen(canPost: true))),
                ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: PasspointBottomNavBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          if (index != _currentIndex) {
            setState(() => _version++);
            if (index == 0) _marker.currentState?.reload();
          }
          setState(() => _currentIndex = index);
        },
        items: const [
          PasspointNavItem(icon: Icons.fact_check_outlined, activeIcon: Icons.fact_check_rounded, label: 'Roster'),
          PasspointNavItem(icon: Icons.groups_outlined, activeIcon: Icons.groups_rounded, label: 'Students'),
          PasspointNavItem(icon: Icons.history_rounded, activeIcon: Icons.history_edu_rounded, label: 'Activity'),
          PasspointNavItem(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: 'Profile'),
        ],
      ),
    );
  }
}
