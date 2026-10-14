import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../models/school_models.dart';
import 'emergency_broadcasts_screen.dart';
import '../../auth/login_screen.dart';

class TeacherClassRosterScreen extends StatefulWidget {
  final int initialIndex;

  const TeacherClassRosterScreen({super.key, this.initialIndex = 0});

  @override
  State<TeacherClassRosterScreen> createState() =>
      _TeacherClassRosterScreenState();
}

class _TeacherClassRosterScreenState extends State<TeacherClassRosterScreen> {
  late int _currentIndex;
  final Map<String, String> _lateRemarks = {};

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  void _showRemarkDialog(BuildContext context, StudentModel student) {
    final controller = TextEditingController(
      text: _lateRemarks[student.id] ?? '',
    );

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Remark: ${student.name}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          content: TextField(
            controller: controller,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Enter attendance or conduct note...',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _lateRemarks[student.id] = controller.text.trim();
                });
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Remark saved for ${student.name}.'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              child: const Text('Save Note'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCountChip({
    required String label,
    required int count,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(
            '$label: $count',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // --- TAB 0: ROSTER ---
  Widget _buildRosterTab(
    SchoolService service,
    List<StudentModel> classStudents,
    int presentCount,
    int lateCount,
    int absentCount,
  ) {
    return Column(
      children: [
        // Classroom Header Stats
        Container(
          padding: const EdgeInsets.all(18),
          color: AppColors.surface,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Primary 3 Classroom',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Room 104 • Lead Teacher: Mr. Michael Johnson',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.brandRed,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Teacher',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.spaceAround,
                children: [
                  _buildCountChip(
                    label: 'Present',
                    count: presentCount,
                    color: AppColors.success,
                  ),
                  _buildCountChip(
                    label: 'Late',
                    count: lateCount,
                    color: AppColors.primaryGold,
                  ),
                  _buildCountChip(
                    label: 'Absent',
                    count: absentCount,
                    color: AppColors.error,
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(color: AppColors.border, height: 1),

        // Students Roll-Call List
        Expanded(
          child: ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 12.0,
            ),
            itemCount: classStudents.length,
            itemBuilder: (context, index) {
              final student = classStudents[index];
              final hasRemark =
                  _lateRemarks.containsKey(student.id) &&
                  _lateRemarks[student.id]!.isNotEmpty;

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: AppColors.primaryGold.withValues(
                              alpha: 0.12,
                            ),
                            child: Text(
                              student.name[0],
                              style: const TextStyle(
                                color: AppColors.primaryGold,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  student.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'ID: ${student.id} • Parent: ${student.parentName}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              hasRemark
                                  ? Icons.comment_rounded
                                  : Icons.add_comment_outlined,
                              size: 20,
                              color: hasRemark
                                  ? AppColors.primaryGold
                                  : AppColors.textMuted,
                            ),
                            onPressed: () =>
                                _showRemarkDialog(context, student),
                            tooltip: 'Add remark',
                          ),
                        ],
                      ),
                      if (hasRemark) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Note: "${_lateRemarks[student.id]}"',
                            style: const TextStyle(
                              fontSize: 11,
                              fontStyle: FontStyle.italic,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),

                      // Attendance status buttons
                      Row(
                        children: [
                          _buildStatusToggle(
                            student: student,
                            targetStatus: 'Present',
                            color: AppColors.success,
                            service: service,
                          ),
                          const SizedBox(width: 8),
                          _buildStatusToggle(
                            student: student,
                            targetStatus: 'Late',
                            color: AppColors.primaryGold,
                            service: service,
                          ),
                          const SizedBox(width: 8),
                          _buildStatusToggle(
                            student: student,
                            targetStatus: 'Absent',
                            color: AppColors.error,
                            service: service,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildStatusToggle({
    required StudentModel student,
    required String targetStatus,
    required Color color,
    required SchoolService service,
  }) {
    final isSelected = student.status == targetStatus;
    return Expanded(
      child: InkWell(
        onTap: () => service.updateAttendance(student.id, targetStatus),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? color : AppColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: isSelected ? color : AppColors.border),
          ),
          alignment: Alignment.center,
          child: Text(
            targetStatus,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: isSelected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  // --- TAB 1: PICKUPS ---
  Widget _buildPickupsTab(SchoolService service) {
    final passes = service.pickupPasses;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          const Text(
            'Classroom Dismissal & Pickups',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Authorized collector list for students in Primary 3 today.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              physics: const BouncingScrollPhysics(),
              itemCount: passes.length,
              itemBuilder: (context, index) {
                final pass = passes[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.background,
                      child: Icon(
                        Icons.badge_rounded,
                        color: AppColors.primaryGold,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      pass.collectorName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: Text(
                      'Child: ${pass.studentName} • ${pass.relationship}',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'PIN: ${pass.tokenCode}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                          color: AppColors.primaryGold,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // --- TAB 2: CLASS PROFILE & SETTINGS ---
  Widget _buildProfileTab() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: AppColors.primaryGold.withValues(
                    alpha: 0.12,
                  ),
                  child: const Text(
                    'MJ',
                    style: TextStyle(
                      color: AppColors.primaryGold,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Mr. Michael Johnson',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Primary 3 Class Lead • Apex Academy',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'michael.j@apexacademy.edu',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Account Switcher Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primaryGold.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.switch_account_rounded, color: AppColors.primaryGold, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Multiple Accounts',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Switch between Teacher, Parent, or Admin roles',
                        style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: () => AccountSwitcherSheet.show(context),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    minimumSize: const Size(0, 34),
                  ),
                  child: const Text('Switch', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: AppColors.error),
            ),
            tileColor: AppColors.error.withValues(alpha: 0.05),
            leading: const Icon(
              Icons.warning_amber_rounded,
              color: AppColors.error,
            ),
            title: const Text(
              'Emergency Lockdown / Alert',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.error,
              ),
            ),
            trailing: const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.error,
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const EmergencyBroadcastsScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 24),

          AppButton(
            text: 'Sign Out Teacher Portal',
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

  @override
  Widget build(BuildContext context) {
    final schoolService = SchoolService.instance;

    final titles = [
      'Primary 3 Roster',
      'Authorized Pickups',
      'Classroom Settings',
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
          animation: schoolService,
          builder: (context, child) {
            final classStudents = schoolService.students
                .where((s) => s.className == 'Primary 3')
                .toList();
            final presentCount = classStudents
                .where((s) => s.status == 'Present')
                .length;
            final lateCount = classStudents
                .where((s) => s.status == 'Late')
                .length;
            final absentCount = classStudents
                .where((s) => s.status == 'Absent')
                .length;

            return IndexedStack(
              index: _currentIndex,
              children: [
                _buildRosterTab(
                  schoolService,
                  classStudents,
                  presentCount,
                  lateCount,
                  absentCount,
                ),
                _buildPickupsTab(schoolService),
                _buildProfileTab(),
              ],
            );
          },
        ),
      ),
      bottomNavigationBar: PasspointBottomNavBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          PasspointNavItem(
            icon: Icons.checklist_outlined,
            activeIcon: Icons.checklist_rounded,
            label: 'Roster',
          ),
          PasspointNavItem(
            icon: Icons.badge_outlined,
            activeIcon: Icons.badge_rounded,
            label: 'Pickups',
          ),
          PasspointNavItem(
            icon: Icons.person_outline_rounded,
            activeIcon: Icons.person_rounded,
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
