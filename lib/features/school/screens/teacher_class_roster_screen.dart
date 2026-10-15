import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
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
  int _currentIndex = 0;
  int _version = 0;
  final _marker = GlobalKey<AttendanceMarkerState>();

  @override
  Widget build(BuildContext context) {
    const titles = ['Attendance', 'My Students', 'Gate Activity', 'My Profile'];
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_currentIndex]),
        centerTitle: true,
        actions: const [NotificationBellButton(), AccountSwitchAppBarButton()],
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
            PagedList<SchoolGateLogEntry>(
              reloadKey: _version,
              header: const SectionLabel('ARRIVALS AND PICKUPS FOR YOUR CLASS'),
              load: (page) => SchoolApi.instance.logs(page: page),
              empty: const EmptyState(icon: Icons.history_rounded, title: 'Nothing yet'),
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
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton.small(
              tooltip: 'Send an alert',
              backgroundColor: AppColors.brandRed,
              foregroundColor: Colors.white,
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SchoolNoticesScreen(canPost: true))),
              child: const Icon(Icons.campaign_rounded),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.endTop,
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
