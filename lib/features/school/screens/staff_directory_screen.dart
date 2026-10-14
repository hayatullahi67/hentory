import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../../core/constants/enums.dart';
import '../models/school_models.dart';

class StaffDirectoryScreen extends StatefulWidget {
  const StaffDirectoryScreen({super.key});

  @override
  State<StaffDirectoryScreen> createState() => _StaffDirectoryScreenState();
}

class _StaffDirectoryScreenState extends State<StaffDirectoryScreen> {
  final List<Map<String, String>> _securityStaff = [
    {'id': 'sec1', 'name': 'Officer Mike Johnson', 'phone': '+234 803 111 2222', 'post': 'Front Gate Main', 'status': 'Active'},
    {'id': 'sec2', 'name': 'Officer Sarah Connor', 'phone': '+234 802 333 4444', 'post': 'Back Gate B', 'status': 'Active'},
    {'id': 'sec3', 'name': 'Officer Steve Rogers', 'phone': '+234 812 555 6666', 'post': 'Front Gate Main', 'status': 'Pending Approval'},
  ];

  void _suspendTeacher(BuildContext context, TeacherModel teacher) {
    // Modify status / reject
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Teacher ${teacher.name} status updated.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _toggleSecurityStatus(int index) {
    setState(() {
      final current = _securityStaff[index]['status'];
      if (current == 'Active') {
        _securityStaff[index]['status'] = 'Suspended';
      } else {
        _securityStaff[index]['status'] = 'Active';
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${_securityStaff[index]['name']} status updated.'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _approveSecurity(int index) {
    setState(() {
      _securityStaff[index]['status'] = 'Active';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${_securityStaff[index]['name']} approved.'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final schoolService = SchoolService.instance;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text('Staff Directory'),
          bottom: const TabBar(
            indicatorColor: AppColors.primaryGold,
            labelColor: AppColors.primaryGold,
            unselectedLabelColor: AppColors.textSecondary,
            labelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            tabs: [
              Tab(text: 'Teachers'),
              Tab(text: 'Security Guards'),
            ],
          ),
        ),
        body: SafeArea(
          child: AnimatedBuilder(
            animation: schoolService,
            builder: (context, child) {
              return TabBarView(
                physics: const BouncingScrollPhysics(),
                children: [
                  // 1. Teachers list
                  _buildTeachersList(schoolService),

                  // 2. Security guards list
                  _buildSecurityList(),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildTeachersList(SchoolService service) {
    final teachers = service.teachers;

    if (teachers.isEmpty) {
      return const Center(
        child: Text('No registered teachers.', style: TextStyle(color: AppColors.textMuted)),
      );
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20.0),
      itemCount: teachers.length,
      itemBuilder: (context, index) {
        final teacher = teachers[index];
        final isActive = teacher.status == AccountStatus.active;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(teacher.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      const SizedBox(height: 4),
                      Text(
                        'Class: ${teacher.assignedClass} • ${teacher.phone}',
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                      ),
                      Text(
                        teacher.email,
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                StatusBadge.fromStatus(teacher.status),
                const SizedBox(width: 8),
                IconButton(
                  icon: Icon(
                    isActive ? Icons.block_rounded : Icons.check_circle_rounded,
                    color: isActive ? AppColors.error : AppColors.success,
                    size: 20,
                  ),
                  onPressed: () => _suspendTeacher(context, teacher),
                  tooltip: isActive ? 'Suspend Teacher' : 'Activate Teacher',
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSecurityList() {
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20.0),
      itemCount: _securityStaff.length,
      itemBuilder: (context, index) {
        final guard = _securityStaff[index];
        final isPending = guard['status'] == 'Pending Approval';
        final isActive = guard['status'] == 'Active';

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(guard['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      const SizedBox(height: 4),
                      Text(
                        'Post: ${guard['post']} • ${guard['phone']}',
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                StatusBadge.custom(
                  text: guard['status']!.toUpperCase(),
                  color: isPending 
                      ? AppColors.pending 
                      : isActive 
                          ? AppColors.success 
                          : AppColors.error,
                ),
                const SizedBox(width: 8),
                if (isPending)
                  IconButton(
                    icon: const Icon(Icons.check_rounded, color: AppColors.success, size: 20),
                    onPressed: () => _approveSecurity(index),
                    tooltip: 'Approve Security',
                  )
                else
                  IconButton(
                    icon: Icon(
                      isActive ? Icons.block_rounded : Icons.check_circle_rounded,
                      color: isActive ? AppColors.error : AppColors.success,
                      size: 20,
                    ),
                    onPressed: () => _toggleSecurityStatus(index),
                    tooltip: isActive ? 'Suspend Security' : 'Activate Security',
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
