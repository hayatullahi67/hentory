import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../../core/constants/enums.dart';
import '../models/super_admin_models.dart';
import '../../auth/login_screen.dart';

class SuperAdminDashboardScreen extends StatefulWidget {
  final int initialIndex;

  const SuperAdminDashboardScreen({super.key, this.initialIndex = 0});

  @override
  State<SuperAdminDashboardScreen> createState() =>
      _SuperAdminDashboardScreenState();
}

class _SuperAdminDashboardScreenState extends State<SuperAdminDashboardScreen> {
  late int _currentIndex;

  // Organizations filter
  final _orgSearchController = TextEditingController();
  String _orgSearchQuery = '';
  String _selectedOrgType = 'All';
  final Set<String> _expandedOrgIds = {};

  // Users filter
  final _userSearchController = TextEditingController();
  String _userSearchQuery = '';
  String _selectedUserRole = 'All';

  // Logs filter
  String _selectedLogResult = 'All';

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  @override
  void dispose() {
    _orgSearchController.dispose();
    _userSearchController.dispose();
    super.dispose();
  }

  // --- TAB 0: OVERVIEW / PULSE ---
  Widget _buildOverviewTab(SuperAdminService service) {
    final activeUsers = service.users
        .where((u) => u.status == AccountStatus.active)
        .length;
    final estateCount = service.organizations
        .where((o) => o.type == 'Estate')
        .length;
    final schoolCount = service.organizations
        .where((o) => o.type == 'School')
        .length;
    final eventCount = service.organizations
        .where((o) => o.type == 'Event')
        .length;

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
                        'PassPoint Global Oversight',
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
                              'All 3 Clusters Operational • 99.9% Uptime',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.success,
                                fontWeight: FontWeight.bold,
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
                    'Super Admin',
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

          // Metrics (Overflow-proof 2x2 rows of reusable StatsCards)
          Row(
            children: [
              Expanded(
                child: StatsCard(
                  label: 'Active Users',
                  value: '${2750 + activeUsers}',
                  trendText: 'Live',
                  onTap: () => setState(() => _currentIndex = 2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatsCard(
                  label: 'Estates',
                  value: '$estateCount',
                  trendText: 'Tenants',
                  onTap: () {
                    setState(() {
                      _currentIndex = 1;
                      _selectedOrgType = 'Estate';
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: StatsCard(
                  label: 'Schools',
                  value: '$schoolCount',
                  trendText: 'Academics',
                  onTap: () {
                    setState(() {
                      _currentIndex = 1;
                      _selectedOrgType = 'School';
                    });
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatsCard(
                  label: 'Events',
                  value: '$eventCount',
                  trendText: 'Active',
                  onTap: () {
                    setState(() {
                      _currentIndex = 1;
                      _selectedOrgType = 'Event';
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),

          // Platform Activity Preview (Matching Image 3 Mockup)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'REAL-TIME PLATFORM LOGS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.8,
                ),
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

          ...service.logs.take(3).map((log) {
            final isSuccess = log.result == 'SUCCESS';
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
                      color: isSuccess ? AppColors.success : AppColors.brandRed,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${log.action} • ${log.targetEntity}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${log.location} • Actor: ${log.who}',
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
                    log.timestamp,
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

  // --- TAB 1: DASHBOARD ADMINS & TENANTS (ACTIVATION & HIERARCHY) ---
  Widget _buildOrganizationsTab(SuperAdminService service) {
    final pendingCount = service.organizations
        .where((o) => o.status == AccountStatus.pending)
        .length;

    final filtered = service.organizations.where((o) {
      final q = _orgSearchQuery.toLowerCase();
      final matches =
          o.name.toLowerCase().contains(q) ||
          o.location.toLowerCase().contains(q) ||
          o.adminName.toLowerCase().contains(q) ||
          o.adminEmail.toLowerCase().contains(q) ||
          o.adminPhone.toLowerCase().contains(q);
      if (!matches) return false;

      if (_selectedOrgType == 'Pending') {
        return o.status == AccountStatus.pending;
      }
      if (_selectedOrgType != 'All' && o.type != _selectedOrgType) {
        return false;
      }
      return true;
    }).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          ModernSearchBar(
            controller: _orgSearchController,
            hintText: 'Search admin name, email, organization...',
            onChanged: (v) => setState(() => _orgSearchQuery = v),
            filterChips: const [
              'All',
              'Pending',
              'Estate',
              'School',
              'Event',
            ],
            selectedFilter: _selectedOrgType,
            onFilterSelected: (t) => setState(() => _selectedOrgType = t),
          ),
          const SizedBox(height: 14),

          // Pending Activation Banner if any
          if (pendingCount > 0 && _selectedOrgType != 'Pending') ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.pending.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.pending.withValues(alpha: 0.35),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.notifications_active_rounded,
                    color: AppColors.pending,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '$pendingCount Admin${pendingCount > 1 ? 's' : ''} Awaiting Activation Approval',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.pending,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => setState(() => _selectedOrgType = 'Pending'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      minimumSize: const Size(0, 28),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Review',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.pending,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'DASHBOARD ADMINS & TENANTS (${filtered.length})',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.8,
                ),
              ),
              if (_selectedOrgType == 'Pending')
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.pending.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$pendingCount Pending',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.pending,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          size: 44,
                          color: AppColors.textSecondary.withValues(alpha: 0.5),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _selectedOrgType == 'Pending'
                              ? 'All Dashboard Admins are currently activated!'
                              : 'No organizations or admins found.',
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 13,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final org = filtered[index];
                      final isPending = org.status == AccountStatus.pending;
                      final isSuspended = org.status == AccountStatus.suspended;
                      final isExpanded = _expandedOrgIds.contains(org.id);

                      final members = service.getMembersForOrganization(org.name);
                      final breakdown = service.getRoleBreakdownForOrganization(org.name);

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(14.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Row 1: Admin & Org Type
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    backgroundColor: isPending
                                        ? AppColors.pending.withValues(alpha: 0.15)
                                        : (isSuspended
                                            ? AppColors.error.withValues(alpha: 0.15)
                                            : AppColors.primaryGold.withValues(alpha: 0.12)),
                                    child: Icon(
                                      org.type == 'Estate'
                                          ? Icons.domain_rounded
                                          : (org.type == 'School'
                                              ? Icons.school_rounded
                                              : Icons.event_rounded),
                                      color: isPending
                                          ? AppColors.pending
                                          : (isSuspended
                                              ? AppColors.error
                                              : AppColors.primaryGold),
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          org.adminName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                            color: AppColors.textPrimary,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${org.type} Admin • ${org.name}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          org.location,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.textMuted,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  StatusBadge.fromStatus(org.status),
                                ],
                              ),

                              // Row 2: Contact Info
                              if (org.adminEmail.isNotEmpty || org.adminPhone.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.background,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    children: [
                                      if (org.adminEmail.isNotEmpty) ...[
                                        const Icon(
                                          Icons.email_outlined,
                                          size: 13,
                                          color: AppColors.textMuted,
                                        ),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            org.adminEmail,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textSecondary,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                      if (org.adminPhone.isNotEmpty) ...[
                                        const SizedBox(width: 8),
                                        const Icon(
                                          Icons.phone_outlined,
                                          size: 13,
                                          color: AppColors.textMuted,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          org.adminPhone,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],

                              const SizedBox(height: 12),

                              // Row 3: Admin Activation Actions
                              Row(
                                children: [
                                  if (isPending) ...[
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        icon: const Icon(
                                          Icons.check_circle_rounded,
                                          size: 17,
                                        ),
                                        label: const Text(
                                          'Activate Admin',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.success,
                                          foregroundColor: Colors.white,
                                          minimumSize: const Size(0, 36),
                                        ),
                                        onPressed: () {
                                          service.setOrganizationStatus(
                                            org.id,
                                            AccountStatus.active,
                                          );
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                '${org.adminName} (${org.name}) has been activated successfully!',
                                              ),
                                              backgroundColor: AppColors.success,
                                              behavior: SnackBarBehavior.floating,
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.error,
                                        side: const BorderSide(
                                          color: AppColors.error,
                                          width: 0.9,
                                        ),
                                        minimumSize: const Size(0, 36),
                                      ),
                                      onPressed: () {
                                        service.setOrganizationStatus(
                                          org.id,
                                          AccountStatus.suspended,
                                        );
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              '${org.adminName} registration declined/suspended.',
                                            ),
                                            backgroundColor: AppColors.error,
                                            behavior: SnackBarBehavior.floating,
                                          ),
                                        );
                                      },
                                      child: const Text(
                                        'Decline',
                                        style: TextStyle(fontSize: 12),
                                      ),
                                    ),
                                  ] else if (isSuspended) ...[
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        icon: const Icon(
                                          Icons.play_arrow_rounded,
                                          size: 18,
                                        ),
                                        label: const Text(
                                          'Reactivate Admin',
                                          style: TextStyle(fontSize: 12),
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.success,
                                          foregroundColor: Colors.white,
                                          minimumSize: const Size(0, 36),
                                        ),
                                        onPressed: () {
                                          service.setOrganizationStatus(
                                            org.id,
                                            AccountStatus.active,
                                          );
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                '${org.adminName} reactivated successfully.',
                                              ),
                                              backgroundColor: AppColors.success,
                                              behavior: SnackBarBehavior.floating,
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ] else ...[
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        icon: const Icon(
                                          Icons.block_rounded,
                                          size: 16,
                                          color: AppColors.error,
                                        ),
                                        label: const Text(
                                          'Suspend Admin',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: AppColors.error,
                                          ),
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          side: const BorderSide(
                                            color: AppColors.error,
                                            width: 0.9,
                                          ),
                                          minimumSize: const Size(0, 36),
                                        ),
                                        onPressed: () {
                                          service.setOrganizationStatus(
                                            org.id,
                                            AccountStatus.suspended,
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                ],
                              ),

                              const SizedBox(height: 10),

                              // Expandable Hierarchy Drilldown Trigger
                              InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () {
                                  setState(() {
                                    if (isExpanded) {
                                      _expandedOrgIds.remove(org.id);
                                    } else {
                                      _expandedOrgIds.add(org.id);
                                    }
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.background,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: AppColors.border,
                                      width: 0.7,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.account_tree_outlined,
                                        size: 16,
                                        color: AppColors.primaryGold,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Organization Hierarchy (${members.length} Registered)',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.textPrimary,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      Icon(
                                        isExpanded
                                            ? Icons.expand_less_rounded
                                            : Icons.expand_more_rounded,
                                        size: 18,
                                        color: AppColors.textSecondary,
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              // Expanded Hierarchy Section
                              if (isExpanded) ...[
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.background.withValues(alpha: 0.5),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: AppColors.border,
                                      width: 0.8,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      // Breakdown Chips
                                      if (breakdown.isNotEmpty) ...[
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 6,
                                          children: breakdown.entries.map((e) {
                                            return Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                color: AppColors.surface,
                                                borderRadius: BorderRadius.circular(6),
                                                border: Border.all(
                                                  color: AppColors.border,
                                                ),
                                              ),
                                              child: Text(
                                                '${e.key.title}: ${e.value}',
                                                style: const TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppColors.primaryGold,
                                                ),
                                              ),
                                            );
                                          }).toList(),
                                        ),
                                        const SizedBox(height: 10),
                                      ],

                                      if (members.isEmpty)
                                        const Padding(
                                          padding: EdgeInsets.symmetric(vertical: 8),
                                          child: Text(
                                            'No members enrolled under this organization yet.',
                                            style: TextStyle(
                                              color: AppColors.textMuted,
                                              fontSize: 11.5,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                        )
                                      else
                                        ...members.map((member) {
                                          return Padding(
                                            padding: const EdgeInsets.only(bottom: 6),
                                            child: Row(
                                              children: [
                                                CircleAvatar(
                                                  radius: 12,
                                                  backgroundColor: AppColors.primaryGold
                                                      .withValues(alpha: 0.15),
                                                  child: Text(
                                                    member.fullName.isNotEmpty
                                                        ? member.fullName[0].toUpperCase()
                                                        : 'U',
                                                    style: const TextStyle(
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.bold,
                                                      color: AppColors.primaryGold,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        member.fullName,
                                                        style: const TextStyle(
                                                          fontSize: 12,
                                                          fontWeight: FontWeight.w600,
                                                          color: AppColors.textPrimary,
                                                        ),
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                      Text(
                                                        '${member.role.title} • ${member.phone}',
                                                        style: const TextStyle(
                                                          fontSize: 10.5,
                                                          color: AppColors.textSecondary,
                                                        ),
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                StatusBadge.fromStatus(member.status),
                                              ],
                                            ),
                                          );
                                        }),
                                    ],
                                  ),
                                ),
                              ],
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

  // --- TAB 2: GLOBAL USERS ---
  Widget _buildUsersTab(SuperAdminService service) {
    final filtered = service.users.where((u) {
      final q = _userSearchQuery.toLowerCase();
      final matches =
          u.fullName.toLowerCase().contains(q) ||
          u.email.toLowerCase().contains(q) ||
          u.organizationName.toLowerCase().contains(q);
      if (!matches) {
        return false;
      }

      if (_selectedUserRole == 'Estate' &&
          !u.role.name.startsWith('estate') &&
          u.role != UserRole.resident) {
        return false;
      }
      if (_selectedUserRole == 'School' &&
          !u.role.name.startsWith('school') &&
          u.role != UserRole.parent &&
          u.role != UserRole.teacher) {
        return false;
      }
      if (_selectedUserRole == 'Event' && !u.role.name.startsWith('event')) {
        return false;
      }

      return true;
    }).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          ModernSearchBar(
            controller: _userSearchController,
            hintText: 'Search user by name, email, org...',
            onChanged: (v) => setState(() => _userSearchQuery = v),
            filterChips: const ['All', 'Estate', 'School', 'Event'],
            selectedFilter: _selectedUserRole,
            onFilterSelected: (r) => setState(() => _selectedUserRole = r),
          ),
          const SizedBox(height: 16),
          Text(
            'REGISTERED USERS (${filtered.length})',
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
                      'No users match filter.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  )
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final user = filtered[index];
                      final isSuspended =
                          user.status == AccountStatus.suspended;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isSuspended
                                ? AppColors.error.withValues(alpha: 0.12)
                                : AppColors.primaryGold.withValues(alpha: 0.12),
                            child: Text(
                              user.fullName[0],
                              style: TextStyle(
                                color: isSuspended
                                    ? AppColors.error
                                    : AppColors.primaryGold,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          title: Text(
                            user.fullName,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            '${user.role.name} • ${user.organizationName}',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              StatusBadge.fromStatus(user.status),
                              IconButton(
                                icon: Icon(
                                  isSuspended
                                      ? Icons.play_arrow_rounded
                                      : Icons.block_rounded,
                                  size: 18,
                                  color: isSuspended
                                      ? AppColors.success
                                      : AppColors.error,
                                ),
                                tooltip: isSuspended
                                    ? 'Activate User'
                                    : 'Suspend User',
                                onPressed: () =>
                                    service.toggleUserStatus(user.id),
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

  // --- TAB 3: AUDIT LOGS ---
  Widget _buildAuditLogsTab(SuperAdminService service) {
    final filtered = service.logs.where((l) {
      if (_selectedLogResult == 'SUCCESS' && l.result != 'SUCCESS') {
        return false;
      }
      if (_selectedLogResult == 'DENIED' && l.result != 'DENIED') {
        return false;
      }
      return true;
    }).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          const Text(
            'Global Gate Verification Audits',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'All QR, PIN, and RFID scans across all organizations.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),

          Row(
            children: ['All', 'SUCCESS', 'DENIED'].map((r) {
              final isSelected = _selectedLogResult == r;
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: FilterChip(
                  label: Text(r),
                  selected: isSelected,
                  onSelected: (_) => setState(() => _selectedLogResult = r),
                  backgroundColor: AppColors.surface,
                  selectedColor: AppColors.primaryGold.withValues(alpha: 0.12),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal,
                    color: isSelected
                        ? AppColors.primaryGold
                        : AppColors.textSecondary,
                  ),
                  side: BorderSide(
                    color: isSelected
                        ? AppColors.primaryGold
                        : AppColors.border,
                  ),
                  showCheckmark: false,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),

          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: Text(
                      'No logs match filter.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  )
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final log = filtered[index];
                      final isSuccess = log.result == 'SUCCESS';

                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: Icon(
                            isSuccess
                                ? Icons.check_circle_rounded
                                : Icons.cancel_rounded,
                            color: isSuccess
                                ? AppColors.success
                                : AppColors.error,
                            size: 20,
                          ),
                          title: Text(
                            '${log.action} • ${log.targetEntity}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          subtitle: Text(
                            '${log.location} • Actor: ${log.who}',
                            style: const TextStyle(fontSize: 11),
                          ),
                          trailing: Text(
                            log.timestamp,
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

  // --- TAB 4: SETTINGS ---
  Widget _buildSettingsTab() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          const Text(
            'System Configuration',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Global platform security rules & encryption policies.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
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
                _buildSettingItem(
                  icon: Icons.qr_code_rounded,
                  title: 'QR Code Expiry Rule',
                  value: '24 Hours Max',
                ),
                const Divider(color: AppColors.border, height: 20),
                _buildSettingItem(
                  icon: Icons.shield_rounded,
                  title: 'Multi-Factor Auth',
                  value: 'Enforced for Admins',
                ),
                const Divider(color: AppColors.border, height: 20),
                _buildSettingItem(
                  icon: Icons.cloud_done_rounded,
                  title: 'Data Encryption',
                  value: 'AES-256 Active',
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
                  child: const Icon(
                    Icons.switch_account_rounded,
                    color: AppColors.primaryGold,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Multiple Accounts',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Switch between Super Admin, Estate, or School profiles',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: () => AccountSwitcherSheet.show(context),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    minimumSize: const Size(0, 34),
                  ),
                  child: const Text(
                    'Switch',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          AppButton(
            text: 'Sign Out Super Admin Console',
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

  Widget _buildSettingItem({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primaryGold, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final adminService = SuperAdminService.instance;

    final titles = [
      'Platform Oversight',
      'Tenants Directory',
      'Global Users',
      'Audit Logs',
      'System Settings',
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
          animation: adminService,
          builder: (context, child) {
            return IndexedStack(
              index: _currentIndex,
              children: [
                _buildOverviewTab(adminService),
                _buildOrganizationsTab(adminService),
                _buildUsersTab(adminService),
                _buildAuditLogsTab(adminService),
                _buildSettingsTab(),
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
            icon: Icons.dashboard_outlined,
            activeIcon: Icons.dashboard_rounded,
            label: 'Pulse',
          ),
          PasspointNavItem(
            icon: Icons.domain_outlined,
            activeIcon: Icons.domain_rounded,
            label: 'Tenants',
          ),
          PasspointNavItem(
            icon: Icons.group_outlined,
            activeIcon: Icons.group_rounded,
            label: 'Users',
          ),
          PasspointNavItem(
            icon: Icons.checklist_rtl_rounded,
            activeIcon: Icons.checklist_rounded,
            label: 'Logs',
          ),
          PasspointNavItem(
            icon: Icons.tune_rounded,
            activeIcon: Icons.settings_rounded,
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
