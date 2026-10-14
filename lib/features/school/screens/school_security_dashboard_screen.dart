import 'dart:io';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../scanner/widgets/manual_code_sheet.dart';
import '../models/school_models.dart';
import '../../auth/login_screen.dart';
import 'school_gate_scanner_screen.dart';

class SchoolSecurityDashboardScreen extends StatefulWidget {
  final int initialIndex;

  const SchoolSecurityDashboardScreen({super.key, this.initialIndex = 0});

  @override
  State<SchoolSecurityDashboardScreen> createState() =>
      _SchoolSecurityDashboardScreenState();
}

class _SchoolSecurityDashboardScreenState
    extends State<SchoolSecurityDashboardScreen> {
  late int _currentIndex;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _handleManualCodeEntry(BuildContext context) {
    ManualCodeSheet.show(
      context: context,
      onVerify: (code) {
        final service = SchoolService.instance;
        final studentIndex = service.students.indexWhere(
          (s) => s.id.toLowerCase() == code.toLowerCase(),
        );
        final passIndex = service.pickupPasses.indexWhere(
          (p) => p.tokenCode == code,
        );

        if (studentIndex != -1) {
          final student = service.students[studentIndex];
          service.updateAttendance(student.id, 'Present');
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Student Entry Verified! ${student.name} marked Present.',
              ),
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppColors.success,
            ),
          );
        } else if (passIndex != -1) {
          final pass = service.pickupPasses[passIndex];
          service.releaseStudent(
            pass.studentId,
            pass.collectorName,
            pass.relationship,
          );
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Release Authorized! Student ${pass.studentName} released to ${pass.collectorName}.',
              ),
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppColors.success,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Invalid Code: $code. No student or release pass matches.',
              ),
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppColors.error,
            ),
          );
        }
      },
    );
  }

  // --- TAB 0: GATE TERMINAL ---
  Widget _buildTerminalTab(
    SchoolService service,
    int arrivedCount,
    int releasedCount,
    int insideCount,
  ) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),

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
                        'School Gate Terminal',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: AppColors.success,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Expanded(
                            child: Text(
                              'Gatehouse Live • Officer David',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.brandRed,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Security',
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

          // 3 Metric Cards (Overflow-proof)
          Row(
            children: [
              Expanded(
                child: StatsCard(
                  label: 'Inside Campus',
                  value: '$insideCount',
                  trendText: 'Students',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatsCard(
                  label: 'Arrived',
                  value: '$arrivedCount',
                  valueColor: AppColors.success,
                  trendText: 'Morning',
                  trendColor: AppColors.success,
                  onTap: () => setState(() => _currentIndex = 2),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatsCard(
                  label: 'Released',
                  value: '$releasedCount',
                  trendText: 'Pickups',
                  trendColor: AppColors.neutral,
                  onTap: () => setState(() => _currentIndex = 1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),

          // High Visibility Scan Buttons
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'GATE VERIFICATION SCANNER',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textSecondary,
                    letterSpacing: 0.8,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  icon: const Icon(Icons.qr_code_scanner_rounded, size: 24),
                  label: const Text(
                    'OPEN SCHOOL GATE SCANNER',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGold,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 54),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const SchoolGateScannerScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  icon: const Icon(Icons.pin_rounded, size: 20),
                  label: const Text(
                    'ENTER PASS CODE / STUDENT ID',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.border, width: 1.2),
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => _handleManualCodeEntry(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // --- TAB 1: DISMISSALS & RELEASES ---
  Widget _buildReleasesTab(SchoolService service) {
    final passes = service.pickupPasses;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          Text(
            'AUTHORIZED PICKUP RELEASES (${passes.length})',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: AppColors.textSecondary,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: passes.isEmpty
                ? const Center(
                    child: Text(
                      'No active pickup authorizations.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  )
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: passes.length,
                    itemBuilder: (context, index) {
                      final pass = passes[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(14.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    pass.collectorName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  StatusBadge.fromStatus(pass.status),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Student: ${pass.studentName} • ${pass.relationship}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Phone: ${pass.collectorPhone}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Code: ${pass.tokenCode}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primaryGold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  ElevatedButton(
                                    onPressed: () {
                                      service.releaseStudent(
                                        pass.studentId,
                                        pass.collectorName,
                                        pass.relationship,
                                      );
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            '${pass.studentName} successfully released to ${pass.collectorName}!',
                                          ),
                                          behavior: SnackBarBehavior.floating,
                                          backgroundColor: AppColors.success,
                                        ),
                                      );
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.success,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 6,
                                      ),
                                      minimumSize: const Size(0, 32),
                                    ),
                                    child: const Text(
                                      'Authorize Release',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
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
      ),
    );
  }

  // --- TAB 2: ARRIVALS LOG ---
  Widget _buildArrivalsTab(SchoolService service) {
    final arrivalLogs = service.gateLogs
        .where((l) => l['type'] == 'arrival')
        .toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          const Text(
            'Morning Arrivals Stream',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Real-time student and staff gate check-in logs.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: arrivalLogs.isEmpty
                ? const Center(
                    child: Text(
                      'No arrivals recorded yet.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  )
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: arrivalLogs.length,
                    itemBuilder: (context, index) {
                      final log = arrivalLogs[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: const Icon(
                            Icons.login_rounded,
                            color: AppColors.success,
                            size: 20,
                          ),
                          title: Text(
                            log['log'] ?? '',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          subtitle: Text(
                            'Terminal 1 • ${log['status'] ?? 'Verified'}',
                            style: const TextStyle(fontSize: 11),
                          ),
                          trailing: Text(
                            log['time'] ?? '',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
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

  // --- TAB 3: STUDENT DIRECTORY ---
  Widget _buildDirectoryTab(SchoolService service) {
    final filtered = service.students.where((s) {
      final q = _searchQuery.toLowerCase();
      return s.name.toLowerCase().contains(q) ||
          s.id.toLowerCase().contains(q) ||
          s.className.toLowerCase().contains(q);
    }).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          ModernSearchBar(
            controller: _searchController,
            hintText: 'Search student name, ID, class...',
            onChanged: (v) => setState(() => _searchQuery = v),
          ),
          const SizedBox(height: 16),
          Text(
            'STUDENTS DIRECTORY (${filtered.length})',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: AppColors.textSecondary,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: Text(
                      'No students match search.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  )
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final s = filtered[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: s.photoUrl != null
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: s.photoUrl!.startsWith('http')
                                        ? Image.network(
                                            s.photoUrl!,
                                            fit: BoxFit.cover,
                                          )
                                        : Image.file(
                                            File(s.photoUrl!),
                                            fit: BoxFit.cover,
                                          ),
                                  )
                                : const Icon(
                                    Icons.child_care_rounded,
                                    color: AppColors.primaryGold,
                                  ),
                          ),
                          title: Text(
                            s.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            '${s.className} • Parent: ${s.parentName} (${s.parentPhone})',
                            style: const TextStyle(fontSize: 11),
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              s.status,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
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

  @override
  Widget build(BuildContext context) {
    final schoolService = SchoolService.instance;

    return Scaffold(
      appBar: AppBar(
        title: const Text('School Gate Terminal'),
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
            final presentStudents = schoolService.students
                .where((s) => s.status == 'Present' || s.status == 'Late')
                .length;
            final arrivedCount = 1087 + presentStudents - 2;
            final releasedCount =
                42 +
                schoolService.gateLogs
                    .where((l) => l['type'] == 'release')
                    .length -
                1;
            final insideCount = arrivedCount - releasedCount;

            return IndexedStack(
              index: _currentIndex,
              children: [
                _buildTerminalTab(
                  schoolService,
                  arrivedCount,
                  releasedCount,
                  insideCount,
                ),
                _buildReleasesTab(schoolService),
                _buildArrivalsTab(schoolService),
                _buildDirectoryTab(schoolService),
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
            icon: Icons.qr_code_scanner_outlined,
            activeIcon: Icons.qr_code_scanner_rounded,
            label: 'Terminal',
          ),
          PasspointNavItem(
            icon: Icons.logout_rounded,
            label: 'Releases',
            badgeCount: schoolService.pickupPasses.isNotEmpty
                ? schoolService.pickupPasses.length
                : null,
          ),
          const PasspointNavItem(icon: Icons.login_rounded, label: 'Arrivals'),
          const PasspointNavItem(
            icon: Icons.badge_outlined,
            activeIcon: Icons.badge_rounded,
            label: 'Directory',
          ),
        ],
      ),
    );
  }
}
