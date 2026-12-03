import 'package:flutter/material.dart';
import '../../../core/services/account_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../notifications/notification_bell_button.dart';
import '../../profile/widgets/profile_tab.dart';
import '../data/school_api.dart';
import '../data/school_models.dart';
import '../widgets/enrol_student_sheet.dart';
import '../widgets/school_ui.dart';
import 'create_pickup_pass_screen.dart';
import 'school_notices_screen.dart';
import 'student_detail_screen.dart';

/// A parent's home: their children with today's status (arrived, left, who
/// collected them), pickup passes for people collecting them, the school
/// gate's record for their children, and alerts from the school.
class ParentDashboardScreen extends StatefulWidget {
  const ParentDashboardScreen({super.key});

  @override
  State<ParentDashboardScreen> createState() => _ParentDashboardScreenState();
}

class _ParentDashboardScreenState extends State<ParentDashboardScreen> {
  static const _passFilters = {'Active': 'active', 'Used': 'used', 'Expired': 'expired', 'Revoked': 'revoked', 'All': null};

  int _currentIndex = 0;
  int _version = 0;
  SchoolDashboard? _dashboard;
  String _passFilter = 'Active';

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    try {
      final dashboard = await SchoolApi.instance.dashboard();
      if (mounted) setState(() => _dashboard = dashboard);
    } catch (_) {
      // The children list below shows its own error and retry.
    }
  }

  void _changed() {
    setState(() => _version++);
    _loadDashboard();
  }

  Future<void> _openStudent(Student student) async {
    final changed = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => StudentDetailScreen(studentId: student.id)));
    if (changed == true) _changed();
  }

  Future<void> _newPickupPass() async {
    final created = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const CreatePickupPassScreen()));
    if (created == true) {
      _changed();
      setState(() {
        _passFilter = 'Active';
        _currentIndex = 1;
      });
    }
  }

  Future<void> _enrol() async {
    if (await showEnrolStudentSheet(context)) _changed();
  }

  // --- TAB 0: CHILDREN ---------------------------------------------------------

  Widget _buildChildrenTab() {
    final school = AccountService.instance.activeMembership?.organization.name ?? 'your school';
    final firstName = AccountService.instance.user?.fullName.split(' ').first ?? '';
    final dashboard = _dashboard;
    return PagedList<Student>(
      reloadKey: _version,
      load: (page) => SchoolApi.instance.students(page: page),
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Hello${firstName.isEmpty ? '' : ', $firstName'} 👋', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          Text(school, style: const TextStyle(color: AppColors.success, fontSize: 12.5, fontWeight: FontWeight.w600)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: StatsCard(
                  label: 'At School Now',
                  value: dashboard == null ? '–' : '${dashboard.children.where((c) => c.today.onCampus).length}',
                  valueColor: AppColors.success,
                  subtext: dashboard == null ? null : 'of ${dashboard.children.length} enrolled',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatsCard(
                  label: 'Pickup Passes',
                  value: dashboard == null ? '–' : '${dashboard.count('activePickupPasses')}',
                  subtext: 'Active now',
                  onTap: () => setState(() => _currentIndex = 1),
                ),
              ),
            ],
          ),
          if ((dashboard?.count('pendingChildren') ?? 0) > 0) ...[
            const SizedBox(height: 10),
            Text(
              '${dashboard!.count('pendingChildren')} student(s) waiting for the school to approve the enrolment.',
              style: const TextStyle(color: AppColors.pending, fontSize: 12.5),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _enrol,
                  icon: const Icon(Icons.add_rounded, color: AppColors.brandRed),
                  label: const Text('Enrol a Student', style: TextStyle(color: AppColors.textPrimary)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _newPickupPass,
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                  label: const Text('Pickup Pass'),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.brandRed, foregroundColor: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const SectionLabel('YOUR STUDENTS'),
        ],
      ),
      empty: EmptyState(
        icon: Icons.child_care_rounded,
        title: 'No students enrolled yet',
        message: 'Enrol your student and the school will confirm it.',
        actionLabel: 'Enrol a Student',
        onAction: _enrol,
      ),
      itemBuilder: (context, student) => StudentTile(student: student, onTap: () => _openStudent(student)),
    );
  }

  // --- TAB 1: PICKUP PASSES ------------------------------------------------------

  Widget _buildPickupsTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
          child: FilterChips(labels: _passFilters.keys.toList(), selected: _passFilter, onSelected: (f) => setState(() => _passFilter = f)),
        ),
        Expanded(
          child: PagedList<PickupPass>(
            reloadKey: '$_passFilter|$_version',
            load: (page) => SchoolApi.instance.pickupPasses(status: _passFilters[_passFilter], page: page),
            header: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppButton(text: 'Authorise Someone to Collect', icon: Icons.person_add_alt_1_rounded, onPressed: _newPickupPass),
            ),
            empty: const EmptyState(
              icon: Icons.qr_code_2_rounded,
              title: 'No pickup passes here',
              message: 'Create one when someone else is collecting your student.',
            ),
            itemBuilder: (context, pass) => PickupPassTile(
              pass: pass,
              onTap: () async {
                if (await showPickupPassSheet(context, pass, canRevoke: true)) _changed();
              },
            ),
          ),
        ),
      ],
    );
  }

  // --- TAB 2: GATE ACTIVITY ------------------------------------------------------

  Widget _buildActivityTab() {
    return PagedList<SchoolGateLogEntry>(
      reloadKey: _version,
      header: const SectionLabel('ARRIVALS AND PICKUPS'),
      load: (page) => SchoolApi.instance.logs(page: page),
      empty: const EmptyState(icon: Icons.history_rounded, title: 'Nothing yet', message: 'When your students arrive or leave school, it shows here.'),
      itemBuilder: (context, log) => SchoolGateLogTile(log: log),
    );
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['My Students', 'Pickup Passes', 'Gate Activity', 'My Profile'];
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_currentIndex]),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'School alerts',
            icon: const Icon(Icons.campaign_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SchoolNoticesScreen())),
          ),
          const NotificationBellButton(),
          const AccountSwitchAppBarButton(),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _currentIndex,
          children: [
            _buildChildrenTab(),
            _buildPickupsTab(),
            _buildActivityTab(),
            ProfileTab(
              extra: [
                ProfileLinkCard(
                  icon: Icons.campaign_rounded,
                  title: 'School Alerts',
                  subtitle: 'Safety alerts, bus delays and notices from the school',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SchoolNoticesScreen())),
                ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: PasspointBottomNavBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          if (index != _currentIndex) _changed();
          setState(() => _currentIndex = index);
        },
        items: const [
          PasspointNavItem(icon: Icons.child_care_outlined, activeIcon: Icons.child_care_rounded, label: 'Students'),
          PasspointNavItem(icon: Icons.qr_code_2_outlined, activeIcon: Icons.qr_code_2_rounded, label: 'Pickups'),
          PasspointNavItem(icon: Icons.history_rounded, activeIcon: Icons.history_edu_rounded, label: 'Activity'),
          PasspointNavItem(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: 'Profile'),
        ],
      ),
    );
  }
}
