import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../../core/constants/enums.dart';
import '../models/school_models.dart';
import '../../super_admin/models/super_admin_models.dart';
import 'emergency_broadcasts_screen.dart';
import '../../auth/login_screen.dart';

class SchoolAdminDashboardScreen extends StatefulWidget {
  final int initialIndex;

  const SchoolAdminDashboardScreen({super.key, this.initialIndex = 0});

  @override
  State<SchoolAdminDashboardScreen> createState() => _SchoolAdminDashboardScreenState();
}

class _SchoolAdminDashboardScreenState extends State<SchoolAdminDashboardScreen> {
  late int _currentIndex;

  // Approvals filter state
  String _selectedApprovalRole = 'Teacher';

  // Classes vs Staff sub-tab
  int _classesStaffSubTab = 0; // 0 = Classes, 1 = Staff

  // Logs filter
  String _selectedLogFilter = 'All';

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  void _showActivationGatedDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: const [
            Icon(Icons.shield_outlined, color: AppColors.pending, size: 24),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Super Admin Activation Required',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        content: const Text(
          'Your School Admin account is currently awaiting review and activation by the Super Admin.\n\nMember onboarding and credential approvals (teachers, parents, students) remain locked until Apex Academy is officially activated in the Super Admin oversight portal.',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.brandRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Understood'),
          ),
        ],
      ),
    );
  }

  Widget _buildPendingActivationBanner({required String entityName}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.pending.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.pending.withValues(alpha: 0.4),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: AppColors.pending,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Account Pending Super Admin Activation',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                    color: AppColors.pending,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$entityName is awaiting activation from the Super Admin. Member onboarding & credential approvals are gated until activated.',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApprovalRequestCard(BuildContext context, SchoolApprovalRequestModel req) {
    final schoolService = SchoolService.instance;
    final isActivated = SuperAdminService.instance.isOrganizationActivated('Apex Academy');

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        req.applicantName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Role: ${req.roleType} • Target: ${req.targetClassOrChild}',
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                StatusBadge.fromStatus(req.status),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => schoolService.rejectRequest(req.id),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                      minimumSize: const Size(0, 34),
                    ),
                    child: const Text('Deny', style: TextStyle(fontSize: 12)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      if (!isActivated) {
                        _showActivationGatedDialog(context);
                        return;
                      }
                      schoolService.approveRequest(req.id);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      minimumSize: const Size(0, 34),
                    ),
                    child: const Text('Approve', style: TextStyle(fontSize: 12)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // --- TAB 0: OVERVIEW ---
  Widget _buildOverviewTab(SchoolService service, List<SchoolApprovalRequestModel> pending) {
    final releasedToday = 42 + service.pickupPasses.length - 1;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),

          if (!SuperAdminService.instance.isOrganizationActivated('Apex Academy'))
            _buildPendingActivationBanner(entityName: 'Apex Academy'),

          // Header
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border, width: 0.9),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Apex Academy Control Center',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(color: AppColors.success, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 6),
                          const Expanded(
                            child: Text(
                              'Campus Protocols Active • Session 2026/2027',
                              style: TextStyle(fontSize: 11, color: AppColors.success, fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.brandRed,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'School Admin',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // 4 Metric Counters (Overflow-proof 2x2 rows of reusable StatsCards)
          Row(
            children: const [
              Expanded(
                child: StatsCard(
                  label: 'Enrolled Students',
                  value: '1,250',
                  trendText: 'Active',
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: StatsCard(
                  label: 'Present Today',
                  value: '1,087',
                  valueColor: AppColors.success,
                  trendText: '87% Rate',
                  trendColor: AppColors.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: StatsCard(
                  label: 'Pending Approvals',
                  value: '${pending.length}',
                  valueColor: pending.isNotEmpty ? AppColors.pending : null,
                  trendText: pending.isNotEmpty ? 'Review Req' : 'Clear',
                  trendColor: pending.isNotEmpty ? AppColors.pending : AppColors.success,
                  onTap: () => setState(() => _currentIndex = 1),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatsCard(
                  label: 'Released Today',
                  value: '$releasedToday',
                  trendText: 'Pickups',
                  trendColor: AppColors.neutral,
                  onTap: () => setState(() => _currentIndex = 3),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Emergency Broadcast Banner
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                const Icon(Icons.emergency_share_rounded, color: AppColors.error, size: 28),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'School Broadcast & Alerts',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.error),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Trigger instant emergency notices to all parents & teachers.',
                        style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const EmergencyBroadcastsScreen()),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.error,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    minimumSize: const Size(0, 34),
                  ),
                  child: const Text('Broadcast', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Recent Activity Preview (Matching Image 3 Mockup)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'LIVE GATE ACTIVITY',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 0.8),
              ),
              TextButton(
                onPressed: () => setState(() => _currentIndex = 3),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 0),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'View All',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.brandRed,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          ...service.gateLogs.take(3).map((log) {
            final isArrival = log['type'] == 'arrival';
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border, width: 0.9),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(right: 12),
                    decoration: BoxDecoration(
                      color: isArrival ? AppColors.success : AppColors.brandRed,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          log['log'] ?? '',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Status: ${log['status'] ?? 'Verified'}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    log['time'] ?? '',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            );
          }),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // --- TAB 1: APPROVALS ---
  Widget _buildApprovalsTab(SchoolService service) {
    final pending = service.approvalRequests.where((r) => r.status == AccountStatus.pending).toList();
    final filtered = pending.where((r) => r.roleType == _selectedApprovalRole).toList();

    final teacherCount = pending.where((r) => r.roleType == 'Teacher').length;
    final parentCount = pending.where((r) => r.roleType == 'Parent').length;
    final studentCount = pending.where((r) => r.roleType == 'Student').length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          const Text(
            'Enrollment & Staff Approvals',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 4),
          const Text(
            'Verify credentials and link teacher and parent profiles to classrooms.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),

          if (!SuperAdminService.instance.isOrganizationActivated('Apex Academy'))
            _buildPendingActivationBanner(entityName: 'Apex Academy'),

          // Role Filter Chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildFilterChip('Teacher', teacherCount),
              _buildFilterChip('Parent', parentCount),
              _buildFilterChip('Student', studentCount),
            ],
          ),
          const SizedBox(height: 16),

          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_circle_outline_rounded, size: 44, color: AppColors.success.withValues(alpha: 0.6)),
                        const SizedBox(height: 10),
                        Text('No pending $_selectedApprovalRole requests.', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                      ],
                    ),
                  )
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) => _buildApprovalRequestCard(context, filtered[index]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String role, int count) {
    final isSelected = _selectedApprovalRole == role;
    return FilterChip(
      label: Text('$role ($count)'),
      selected: isSelected,
      onSelected: (_) => setState(() => _selectedApprovalRole = role),
      selectedColor: AppColors.primaryGold.withValues(alpha: 0.15),
      backgroundColor: AppColors.surface,
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
        color: isSelected ? AppColors.primaryGold : AppColors.textSecondary,
      ),
      side: BorderSide(
        color: isSelected ? AppColors.primaryGold : AppColors.border,
        width: isSelected ? 1.2 : 0.8,
      ),
      showCheckmark: false,
    );
  }

  // --- TAB 2: CLASSES & STAFF ---
  Widget _buildClassesStaffTab() {
    final classes = [
      {'name': 'Primary 1', 'teacher': 'Mrs. Grace Okon', 'students': '28 Students', 'room': 'Room 101'},
      {'name': 'Primary 2', 'teacher': 'Mr. Samuel Ade', 'students': '30 Students', 'room': 'Room 102'},
      {'name': 'Primary 3', 'teacher': 'Mr. Michael Johnson', 'students': '25 Students', 'room': 'Room 104'},
      {'name': 'JSS 1', 'teacher': 'Dr. Alabi', 'students': '34 Students', 'room': 'Room 201'},
      {'name': 'SSS 2', 'teacher': 'Mrs. Chioma Nwachukwu', 'students': '32 Students', 'room': 'Science Lab A'},
    ];

    final staff = [
      {'name': 'Mr. Michael Johnson', 'role': 'Primary 3 Lead Teacher', 'phone': '+234 803 111 0001'},
      {'name': 'Mrs. Grace Okon', 'role': 'Primary 1 Class Teacher', 'phone': '+234 803 111 0002'},
      {'name': 'Mr. Samuel Ade', 'role': 'Primary 2 Class Teacher', 'phone': '+234 803 111 0003'},
      {'name': 'Dr. Alabi', 'role': 'JSS Section Coordinator', 'phone': '+234 803 111 0004'},
      {'name': 'Officer David', 'role': 'School Gate Security Lead', 'phone': '+234 803 111 0005'},
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          // Sub-Tab Segmented Control
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _classesStaffSubTab = 0),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: _classesStaffSubTab == 0 ? AppColors.surface : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: _classesStaffSubTab == 0
                            ? [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4)]
                            : null,
                      ),
                      child: Text(
                        'Classrooms (${classes.length})',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: _classesStaffSubTab == 0 ? FontWeight.bold : FontWeight.w500,
                          color: _classesStaffSubTab == 0 ? AppColors.primaryGold : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _classesStaffSubTab = 1),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: _classesStaffSubTab == 1 ? AppColors.surface : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: _classesStaffSubTab == 1
                            ? [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4)]
                            : null,
                      ),
                      child: Text(
                        'Staff Directory (${staff.length})',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: _classesStaffSubTab == 1 ? FontWeight.bold : FontWeight.w500,
                          color: _classesStaffSubTab == 1 ? AppColors.primaryGold : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          Expanded(
            child: _classesStaffSubTab == 0
                ? ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: classes.length,
                    itemBuilder: (context, index) {
                      final c = classes[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.primaryGold.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.meeting_room_rounded, color: AppColors.primaryGold, size: 20),
                          ),
                          title: Text(c['name']!, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          subtitle: Text('Teacher: ${c['teacher']} • ${c['room']}', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Text(c['students']!, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      );
                    },
                  )
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: staff.length,
                    itemBuilder: (context, index) {
                      final s = staff[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppColors.primaryGold.withValues(alpha: 0.12),
                            child: Text(s['name']![0], style: const TextStyle(color: AppColors.primaryGold, fontWeight: FontWeight.bold)),
                          ),
                          title: Text(s['name']!, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          subtitle: Text('${s['role']} • ${s['phone']}', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                          trailing: const Icon(Icons.phone_rounded, color: AppColors.primaryGold, size: 18),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  // --- TAB 3: SAFETY & AUDITS ---
  Widget _buildAuditsTab(SchoolService service) {
    final filtered = service.gateLogs.where((l) {
      if (_selectedLogFilter == 'Arrivals' && l['type'] != 'arrival') return false;
      if (_selectedLogFilter == 'Releases' && l['type'] != 'release') return false;
      return true;
    }).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          const Text('Student Release & Arrival Audits', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
          const SizedBox(height: 4),
          const Text('Verifiable log trail for every student gate movement.', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 14),

          Row(
            children: ['All', 'Arrivals', 'Releases'].map((f) {
              final isSelected = _selectedLogFilter == f;
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: FilterChip(
                  label: Text(f),
                  selected: isSelected,
                  onSelected: (_) => setState(() => _selectedLogFilter = f),
                  backgroundColor: AppColors.surface,
                  selectedColor: AppColors.primaryGold.withValues(alpha: 0.12),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    color: isSelected ? AppColors.primaryGold : AppColors.textSecondary,
                  ),
                  side: BorderSide(
                    color: isSelected ? AppColors.primaryGold : AppColors.border,
                  ),
                  showCheckmark: false,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),

          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('No gate logs for this filter.', style: TextStyle(color: AppColors.textMuted)))
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final log = filtered[index];
                      final isArrival = log['type'] == 'arrival';

                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: Icon(
                            isArrival ? Icons.login_rounded : Icons.logout_rounded,
                            color: isArrival ? AppColors.success : AppColors.primaryGold,
                            size: 20,
                          ),
                          title: Text(log['log'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          subtitle: Text('Status: ${log['status'] ?? 'Verified'}', style: const TextStyle(fontSize: 11)),
                          trailing: Text(log['time'] ?? '', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  // --- TAB 4: SETTINGS ---
  Widget _buildSettingsTab() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          const Text('School Profile & Settings', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
          const SizedBox(height: 4),
          const Text('Institution information and safety policies.', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 20),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                _buildSettingItem(icon: Icons.school_rounded, title: 'Institution', value: 'Apex Academy Portals'),
                const Divider(color: AppColors.border, height: 20),
                _buildSettingItem(icon: Icons.calendar_month_rounded, title: 'Academic Session', value: '2026 / 2027 Term 1'),
                const Divider(color: AppColors.border, height: 20),
                _buildSettingItem(icon: Icons.shield_rounded, title: 'Gate Verification', value: 'Mandatory QR + PIN'),
              ],
            ),
          ),
          const SizedBox(height: 24),

          AppButton(
            text: 'Sign Out Admin Portal',
            isSecondary: true,
            icon: Icons.logout_rounded,
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildSettingItem({required IconData icon, required String title, required String value}) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primaryGold, size: 20),
        const SizedBox(width: 12),
        Expanded(child: Text(title, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary))),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final schoolService = SchoolService.instance;
    final pendingCount = schoolService.approvalRequests.where((r) => r.status == AccountStatus.pending).length;

    final titles = [
      'School Admin Control',
      'Approval Requests',
      'Classes & Staff',
      'Safety Audits',
      'School Settings',
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_currentIndex]),
        centerTitle: true,
        actions: [
          const AccountSwitchAppBarButton(),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: AppColors.error),
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: AnimatedBuilder(
          animation: Listenable.merge([schoolService, SuperAdminService.instance]),
          builder: (context, child) {
            final pending = schoolService.approvalRequests.where((r) => r.status == AccountStatus.pending).toList();

            return IndexedStack(
              index: _currentIndex,
              children: [
                _buildOverviewTab(schoolService, pending),
                _buildApprovalsTab(schoolService),
                _buildClassesStaffTab(),
                _buildAuditsTab(schoolService),
                _buildSettingsTab(),
              ],
            );
          },
        ),
      ),
      bottomNavigationBar: PasspointBottomNavBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: [
          const PasspointNavItem(
            icon: Icons.dashboard_outlined,
            activeIcon: Icons.dashboard_rounded,
            label: 'Overview',
          ),
          PasspointNavItem(
            icon: Icons.how_to_reg_outlined,
            activeIcon: Icons.how_to_reg_rounded,
            label: 'Approvals',
            badgeCount: pendingCount > 0 ? pendingCount : null,
          ),
          const PasspointNavItem(
            icon: Icons.class_outlined,
            activeIcon: Icons.class_rounded,
            label: 'Classes/Staff',
          ),
          const PasspointNavItem(
            icon: Icons.checklist_rtl_rounded,
            activeIcon: Icons.checklist_rounded,
            label: 'Audits',
          ),
          const PasspointNavItem(
            icon: Icons.tune_rounded,
            activeIcon: Icons.settings_rounded,
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
