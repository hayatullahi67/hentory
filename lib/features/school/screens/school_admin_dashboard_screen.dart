import 'dart:async';

import 'package:flutter/material.dart';
import '../../../core/services/account_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/period_log_view.dart';
import '../../../core/widgets/stats_charts.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/auth_flow.dart';
import '../../notifications/notification_bell_button.dart';
import '../../profile/widgets/profile_tab.dart';
import '../data/school_api.dart';
import '../data/school_models.dart';
import '../widgets/create_school_user_sheet.dart';
import '../widgets/enrol_student_sheet.dart';
import '../widgets/school_ui.dart';
import 'class_attendance_log_screen.dart';
import 'school_classes_screen.dart';
import 'school_notices_screen.dart';
import 'student_detail_screen.dart';

/// The school admin's console: today's numbers, approvals (students, staff,
/// parents and class moves), students, staff, the gate log and settings.
class SchoolAdminDashboardScreen extends StatefulWidget {
  const SchoolAdminDashboardScreen({super.key});

  @override
  State<SchoolAdminDashboardScreen> createState() => _SchoolAdminDashboardScreenState();
}

class _SchoolAdminDashboardScreenState extends State<SchoolAdminDashboardScreen> {
  static const _studentFilters = {'Enrolled': 'active', 'Pending': 'pending', 'Withdrawn': 'withdrawn', 'Rejected': 'rejected'};
  static const _staffFilters = {'Teachers': 'teacher', 'Parents': 'parent', 'Portal': 'school_security'};
  static const _logFilters = {'All': (null, null), 'Arrivals': ('arrival', 'success'), 'Releases': ('release', 'success'), 'Refused': (null, 'denied')};

  int _currentIndex = 0;
  int _version = 0;
  SchoolDashboard? _dashboard;
  Object? _dashboardError;

  List<Student>? _pendingStudents;
  List<PendingMember>? _pendingMembers;
  List<ClassChangeRequest>? _classMoves;
  Object? _approvalsError;
  final Set<String> _deciding = {};

  String _studentFilter = 'Enrolled';
  String _studentSearch = '';
  String _staffFilter = 'Teachers';
  String _staffSearch = '';
  String _logFilter = 'All';
  String _logSearch = '';
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _refresh() => Future.wait([_loadDashboard(), _loadApprovals()]);

  Future<void> _loadDashboard() async {
    try {
      final dashboard = await SchoolApi.instance.dashboard();
      if (mounted) {
        setState(() {
          _dashboard = dashboard;
          _dashboardError = null;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _dashboardError = error);
    }
  }

  Future<void> _loadApprovals() async {
    try {
      final results = await Future.wait([
        SchoolApi.instance.students(status: 'pending'),
        SchoolApi.instance.pendingRegistrations(),
        SchoolApi.instance.classChangeRequests(),
      ]);
      if (mounted) {
        setState(() {
          _pendingStudents = (results[0] as Paged<Student>).items;
          _pendingMembers = results[1] as List<PendingMember>;
          _classMoves = results[2] as List<ClassChangeRequest>;
          _approvalsError = null;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _approvalsError = error);
    }
  }

  void _changed() {
    setState(() => _version++);
    _refresh();
  }

  void _debounced(void Function() apply) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) setState(apply);
    });
  }

  Future<void> _open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    _changed();
  }

  Future<void> _decide(String key, Future<void> Function() action, String done) async {
    setState(() => _deciding.add(key));
    try {
      await action();
      if (!mounted) return;
      showSuccessSnack(context, done);
      _changed();
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _deciding.remove(key));
    }
  }

  Widget _approveReject(String key, {required VoidCallback onApprove, required VoidCallback onReject}) {
    if (_deciding.contains(key)) {
      return const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.brandRed));
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(tooltip: 'Reject', icon: const Icon(Icons.close_rounded, color: AppColors.error), onPressed: onReject),
        IconButton(tooltip: 'Approve', icon: const Icon(Icons.check_circle_rounded, color: AppColors.success), onPressed: onApprove),
      ],
    );
  }

  // --- Overview ----------------------------------------------------------------

  Widget _buildOverviewTab() {
    final dashboard = _dashboard;
    final school = AccountService.instance.activeMembership?.organization.name ?? 'Your school';
    String n(String key) => dashboard == null ? '–' : '${dashboard.count(key)}';
    final waiting = (_pendingStudents?.length ?? 0) + (_pendingMembers?.length ?? 0) + (_classMoves?.length ?? 0);
    return RefreshIndicator(
      color: AppColors.brandRed,
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Text(school, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const Text('School overview for today', style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
          const SizedBox(height: 16),
          if (waiting > 0) ...[
            Material(
              color: AppColors.pending.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              child: ListTile(
                onTap: () => setState(() => _currentIndex = 1),
                leading: const Icon(Icons.how_to_reg_rounded, color: AppColors.pending),
                title: Text('$waiting request${waiting == 1 ? '' : 's'} waiting for you',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.pending)),
                subtitle: const Text('Enrolments, staff, parents and class moves', style: TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.pending),
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (dashboard != null && dashboard.count('classes') == 0) ...[
            Material(
              color: AppColors.brandRed.withValues(alpha: 0.12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: AppColors.brandRed.withValues(alpha: 0.45)),
              ),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                onTap: () => _open(const SchoolClassesScreen()),
                leading: const Icon(Icons.class_rounded, color: AppColors.brandRed),
                title: const Text('Add your school\'s classes', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text(
                  'Tap here to add classes first so you can enrol students and assign teachers.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.brandRed),
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (dashboard == null && _dashboardError != null)
            EmptyState.error(_dashboardError!, onRetry: _refresh)
          else ...[
            Row(
              children: [
                Expanded(child: StatsCard(label: 'Students', value: n('enrolledStudents'), subtext: 'Enrolled', onTap: () => setState(() => _currentIndex = 2))),
                const SizedBox(width: 10),
                Expanded(
                  child: StatsCard(
                    label: 'Present Today',
                    value: n('presentToday'),
                    valueColor: AppColors.success,
                    subtext: dashboard == null ? null : '${dashboard.count('lateToday')} late • ${dashboard.count('absentToday')} absent',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: StatsCard(label: 'On Campus', value: n('onCampus'), subtext: 'Right now')),
                const SizedBox(width: 10),
                Expanded(child: StatsCard(label: 'Released', value: n('releasedToday'), subtext: 'Gone home today', onTap: () => setState(() => _currentIndex = 4))),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: StatsCard(
                    label: 'Staff',
                    value: dashboard == null ? '–' : '${dashboard.count('teachers') + dashboard.count('security')}',
                    subtext: dashboard == null ? null : '${dashboard.count('teachers')} teachers • ${dashboard.count('security')} portal',
                    onTap: () => setState(() => _currentIndex = 3),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatsCard(
                    label: 'Classes',
                    value: n('classes'),
                    subtext: dashboard == null
                        ? null
                        : dashboard.count('classes') == 0
                            ? 'Tap to add classes'
                            : '${dashboard.count('parents')} parents',
                    onTap: () => _open(const SchoolClassesScreen()),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 22),
          const SectionLabel('QUICK ACTIONS'),
          Row(
            children: [
              Expanded(child: _quickAction(Icons.class_rounded, 'Add Class', () => _open(const SchoolClassesScreen()))),
              const SizedBox(width: 10),
              Expanded(child: _quickAction(Icons.person_add_rounded, 'Add Student', () async {
                if (await showEnrolStudentSheet(context)) _changed();
              })),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _quickAction(Icons.badge_rounded, 'Create User', () async {
                if (await showCreateSchoolUserSheet(context)) _changed();
              })),
              const SizedBox(width: 10),
              Expanded(child: _quickAction(Icons.fact_check_rounded, 'Attendance Log', () => _open(const ClassAttendanceLogScreen()))),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _quickAction(Icons.campaign_rounded, 'Send Alert', () => _open(const SchoolNoticesScreen(canPost: true, canDeleteAny: true)))),
            ],
          ),
          const SizedBox(height: 20),
          if (dashboard != null) ...[
            StatsBarChartCard(
              title: 'Today\'s Attendance',
              subtitle: '${dashboard.count('enrolledStudents')} enrolled students',
              bars: [
                BarDatum(label: 'Present', value: dashboard.count('presentToday'), color: AppColors.success),
                BarDatum(label: 'Late', value: dashboard.count('lateToday'), color: AppColors.pending),
                BarDatum(label: 'Absent', value: dashboard.count('absentToday'), color: AppColors.error),
              ],
            ),
            const SizedBox(height: 14),
          ],
          DatedActivityChartCard<SchoolGateLogEntry>(
            title: 'Gate Activity Statistics',
            reloadKey: _version,
            load: (page) => SchoolApi.instance.logs(page: page),
            timeOf: (log) => log.time,
            buildBars: (items) => [
              BarDatum(label: 'Arrivals', value: items.where((l) => !l.isDenied && !l.isRelease).length, color: AppColors.success),
              BarDatum(label: 'Releases', value: items.where((l) => !l.isDenied && l.isRelease).length, color: AppColors.pending),
              BarDatum(label: 'Refused', value: items.where((l) => l.isDenied).length, color: AppColors.error),
            ],
          ),
        ],
      ),
    );
  }

  Widget _quickAction(IconData icon, String label, VoidCallback onTap) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AppColors.border)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          child: Column(
            children: [
              Icon(icon, color: AppColors.brandRed, size: 26),
              const SizedBox(height: 8),
              Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5), textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }

  // --- Approvals ---------------------------------------------------------------

  Widget _buildApprovalsTab() {
    final students = _pendingStudents;
    final members = _pendingMembers;
    final moves = _classMoves;
    return RefreshIndicator(
      color: AppColors.brandRed,
      onRefresh: _loadApprovals,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          if (students == null && _approvalsError != null)
            EmptyState.error(_approvalsError!, onRetry: _loadApprovals)
          else if (students == null || members == null || moves == null)
            const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: AppColors.brandRed)))
          else ...[
            SectionLabel('STUDENT ENROLMENTS (${students.length})'),
            if (students.isEmpty)
              const EmptyState(icon: Icons.child_care_outlined, title: 'No enrolments waiting')
            else
              for (final student in students)
                StudentTile(
                  student: student,
                  onTap: () => _open(StudentDetailScreen(studentId: student.id)),
                  trailing: _approveReject(
                    's${student.id}',
                    onApprove: () => _decide('s${student.id}', () => SchoolApi.instance.setStudentStatus(student.id, 'active'),
                        '${student.fullName} is enrolled. The parent is told.'),
                    onReject: () async {
                      if (await confirmAction(context, title: 'Reject enrolment?', message: 'The parent is told.', confirmLabel: 'Reject')) {
                        await _decide('s${student.id}', () => SchoolApi.instance.setStudentStatus(student.id, 'rejected'), 'Enrolment rejected.');
                      }
                    },
                  ),
                ),
            const SizedBox(height: 20),
            SectionLabel('STAFF AND PARENTS (${members.length})'),
            if (members.isEmpty)
              const EmptyState(icon: Icons.how_to_reg_outlined, title: 'No sign-ups waiting')
            else
              for (final member in members)
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    title: Text(member.fullName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    subtitle: Text(
                      [member.roleLabel, ?member.className, member.email].join(' • '),
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                    trailing: _approveReject(
                      'm${member.id}',
                      onApprove: () => _decide('m${member.id}', () => SchoolApi.instance.reviewRegistration(member.id, 'active'),
                          '${member.fullName} is approved and can sign in.'),
                      onReject: () async {
                        if (await confirmAction(context, title: 'Reject ${member.fullName}?', message: 'They are told.', confirmLabel: 'Reject')) {
                          await _decide('m${member.id}', () => SchoolApi.instance.reviewRegistration(member.id, 'rejected'), 'Registration rejected.');
                        }
                      },
                    ),
                  ),
                ),
            const SizedBox(height: 20),
            SectionLabel('CLASS MOVES (${moves.length})'),
            if (moves.isEmpty)
              const EmptyState(icon: Icons.swap_horiz_rounded, title: 'No class moves requested')
            else
              for (final move in moves)
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    title: Text(move.fullName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    subtitle: Text('${move.from ?? 'No class'}  →  ${move.to ?? '?'}', style: const TextStyle(fontSize: 12.5)),
                    trailing: _approveReject(
                      'c${move.membershipId}',
                      onApprove: () => _decide('c${move.membershipId}', () => SchoolApi.instance.decideClassChange(move.membershipId, approve: true),
                          '${move.fullName} now teaches ${move.to}.'),
                      onReject: () => _decide('c${move.membershipId}', () => SchoolApi.instance.decideClassChange(move.membershipId, approve: false),
                          'The class move was refused.'),
                    ),
                  ),
                ),
          ],
        ],
      ),
    );
  }

  // --- Students ----------------------------------------------------------------

  Widget _searchField(String hint, ValueChanged<String> onChanged) => TextField(
        decoration: InputDecoration(hintText: hint, prefixIcon: const Icon(Icons.search_rounded)),
        onChanged: onChanged,
      );

  Widget _buildStudentsTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
          child: _searchField('Search by name or card code', (v) => _debounced(() => _studentSearch = v.trim())),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: FilterChips(labels: _studentFilters.keys.toList(), selected: _studentFilter, onSelected: (f) => setState(() => _studentFilter = f)),
        ),
        Expanded(
          child: PagedList<Student>(
            reloadKey: '$_studentFilter|$_studentSearch|$_version',
            load: (page) => SchoolApi.instance.students(
              status: _studentFilters[_studentFilter],
              search: _studentSearch.isEmpty ? null : _studentSearch,
              page: page,
            ),
            header: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: OutlinedButton.icon(
                onPressed: () async {
                  if (await showEnrolStudentSheet(context)) _changed();
                },
                icon: const Icon(Icons.person_add_rounded, color: AppColors.brandRed),
                label: const Text('Add a student', style: TextStyle(color: AppColors.textPrimary)),
              ),
            ),
            empty: const EmptyState(icon: Icons.groups_outlined, title: 'No students here'),
            itemBuilder: (context, student) => StudentTile(student: student, onTap: () => _open(StudentDetailScreen(studentId: student.id))),
          ),
        ),
      ],
    );
  }

  // --- Staff -------------------------------------------------------------------

  Future<void> _memberActions(SchoolMember member) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: CircleAvatar(child: Text(member.initials)),
              title: Text(member.fullName, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text([member.roleLabel, member.email, ?member.phone].join(' • ')),
            ),
            const Divider(color: AppColors.border),
            if (member.role == 'teacher' && member.status == 'active')
              ListTile(leading: const Icon(Icons.class_rounded), title: const Text('Assign a class'), onTap: () => Navigator.pop(context, 'class')),
            if (member.role == 'school_security' && member.status == 'active')
              ListTile(leading: const Icon(Icons.edit_location_alt_rounded), title: const Text('Change gate or shift'), onTap: () => Navigator.pop(context, 'post')),
            if (member.status == 'active')
              ListTile(
                leading: const Icon(Icons.pause_circle_outline_rounded, color: AppColors.error),
                title: const Text('Suspend', style: TextStyle(color: AppColors.error)),
                onTap: () => Navigator.pop(context, 'suspend'),
              )
            else
              ListTile(leading: const Icon(Icons.check_circle_outline_rounded, color: AppColors.success), title: const Text('Activate'), onTap: () => Navigator.pop(context, 'activate')),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;
    switch (action) {
      case 'class':
        final List<SchoolClassInfo> classes;
        try {
          classes = await SchoolApi.instance.classes();
        } catch (error) {
          if (mounted) showErrorSnack(context, error);
          return;
        }
        if (!mounted) return;
        if (classes.isEmpty) {
          showErrorSnack(context, 'Add your classes first (Settings → Classes).');
          return;
        }
        final classId = await showModalBottomSheet<int>(
          context: context,
          backgroundColor: AppColors.surface,
          isScrollControlled: true,
          builder: (context) => SafeArea(
            child: ListView(
              shrinkWrap: true,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('Class for ${member.fullName}', style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
                for (final c in classes)
                  ListTile(
                    title: Text(c.name),
                    trailing: c.id == member.classId ? const Icon(Icons.check_rounded, color: AppColors.success) : null,
                    onTap: () => Navigator.pop(context, c.id),
                  ),
              ],
            ),
          ),
        );
        if (classId != null) {
          await _decide('t${member.id}', () => SchoolApi.instance.assignTeacher(member.id, classId), '${member.fullName}\'s class was changed.');
        }
      case 'post':
        final gate = TextEditingController(text: member.assignedGate ?? '');
        final shift = TextEditingController(text: member.shift ?? '');
        final save = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('Post ${member.fullName}'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: gate, decoration: const InputDecoration(labelText: 'Gate')),
                TextField(controller: shift, decoration: const InputDecoration(labelText: 'Shift')),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
              ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
            ],
          ),
        );
        if (save == true) {
          await _decide('p${member.id}', () => SchoolApi.instance.postSecurity(member.id, gate: gate.text, shift: shift.text), 'Posting updated.');
        }
      case 'suspend':
        if (await confirmAction(context, title: 'Suspend ${member.fullName}?', message: 'They cannot use this school account until you activate it.', confirmLabel: 'Suspend')) {
          await _decide('x${member.id}', () => SchoolApi.instance.reviewRegistration(member.id, 'suspended'), '${member.fullName} was suspended.');
        }
      case 'activate':
        await _decide('x${member.id}', () => SchoolApi.instance.reviewRegistration(member.id, 'active'), '${member.fullName} is active.');
    }
  }

  Widget _buildStaffTab() {
    final role = _staffFilters[_staffFilter]!;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
          child: _searchField('Search name, email or phone', (v) => _debounced(() => _staffSearch = v.trim())),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: FilterChips(labels: _staffFilters.keys.toList(), selected: _staffFilter, onSelected: (f) => setState(() => _staffFilter = f)),
        ),
        Expanded(
          child: PagedList<SchoolMember>(
            reloadKey: '$_staffFilter|$_staffSearch|$_version',
            load: (page) => SchoolApi.instance.members(role: role, search: _staffSearch.isEmpty ? null : _staffSearch, page: page),
            header: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: OutlinedButton.icon(
                onPressed: () async {
                  if (await showCreateSchoolUserSheet(context, role: role)) _changed();
                },
                icon: const Icon(Icons.person_add_alt_1_rounded, color: AppColors.brandRed),
                label: Text('Create a ${_staffFilter.toLowerCase().replaceAll(RegExp(r's$'), '')}', style: const TextStyle(color: AppColors.textPrimary)),
              ),
            ),
            empty: const EmptyState(icon: Icons.badge_outlined, title: 'Nobody here yet'),
            itemBuilder: (context, member) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                onTap: () => _memberActions(member),
                leading: CircleAvatar(
                  backgroundColor: AppColors.brandRed.withValues(alpha: 0.13),
                  child: Text(member.initials, style: const TextStyle(color: AppColors.brandRed, fontWeight: FontWeight.bold)),
                ),
                title: Text(member.fullName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                subtitle: Text(
                  switch (member.role) {
                    'teacher' => member.className ?? 'No class assigned',
                    'parent' => '${member.childrenCount} student${member.childrenCount == 1 ? '' : 's'} • ${member.email}',
                    _ => [member.assignedGate ?? 'No gate', member.shift ?? 'No shift'].join(' • '),
                  },
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                trailing: Pill(
                  member.status[0].toUpperCase() + member.status.substring(1),
                  member.status == 'active' ? AppColors.success : (member.status == 'pending' ? AppColors.pending : AppColors.error),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // --- Gate log ----------------------------------------------------------------

  Widget _buildLogsTab() {
    final (action, result) = _logFilters[_logFilter]!;
    return PeriodLogView<SchoolGateLogEntry>(
      reloadKey: '$_logFilter|$_logSearch|$_version',
      load: (page) => SchoolApi.instance.logs(
        action: action,
        result: result,
        search: _logSearch.isEmpty ? null : _logSearch,
        page: page,
      ),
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
      emptyTitle: 'No gate activity',
      itemBuilder: (context, log) => SchoolGateLogTile(log: log),
    );
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['School Admin', 'Approvals', 'Students', 'Staff & Parents', 'Gate Log', 'Settings'];
    final waiting = (_pendingStudents?.length ?? 0) + (_pendingMembers?.length ?? 0) + (_classMoves?.length ?? 0);
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_currentIndex]),
        centerTitle: true,
        actions: [
          const NotificationBellButton(),
          const AccountSwitchAppBarButton(),
          IconButton(tooltip: 'Sign out', icon: const Icon(Icons.logout_rounded, color: AppColors.error), onPressed: () => signOut(context)),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _currentIndex,
          children: [
            _buildOverviewTab(),
            _buildApprovalsTab(),
            _buildStudentsTab(),
            _buildStaffTab(),
            _buildLogsTab(),
            ProfileTab(
              extra: [
                ProfileLinkCard(
                  icon: Icons.class_rounded,
                  title: 'Classes',
                  subtitle: 'Add, rename and view classes and today\'s attendance',
                  onTap: () => _open(const SchoolClassesScreen()),
                ),
                ProfileLinkCard(
                  icon: Icons.fact_check_rounded,
                  title: 'Class Attendance Log',
                  subtitle: 'View attendance records for any class by date',
                  onTap: () => _open(const ClassAttendanceLogScreen()),
                ),
                ProfileLinkCard(
                  icon: Icons.campaign_rounded,
                  title: 'School Alerts',
                  subtitle: 'Send safety alerts, bus delays and notices',
                  onTap: () => _open(const SchoolNoticesScreen(canPost: true, canDeleteAny: true)),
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
        items: [
          const PasspointNavItem(icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard_rounded, label: 'Overview'),
          PasspointNavItem(icon: Icons.how_to_reg_outlined, activeIcon: Icons.how_to_reg_rounded, label: 'Approvals', badgeCount: waiting > 0 ? waiting : null),
          const PasspointNavItem(icon: Icons.groups_outlined, activeIcon: Icons.groups_rounded, label: 'Students'),
          const PasspointNavItem(icon: Icons.badge_outlined, activeIcon: Icons.badge_rounded, label: 'Staff'),
          const PasspointNavItem(icon: Icons.receipt_long_outlined, activeIcon: Icons.receipt_long_rounded, label: 'Gate Log'),
          const PasspointNavItem(icon: Icons.settings_outlined, activeIcon: Icons.settings_rounded, label: 'Settings'),
        ],
      ),
    );
  }
}
