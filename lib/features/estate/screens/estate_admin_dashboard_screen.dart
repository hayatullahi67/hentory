import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../../core/constants/enums.dart';
import '../models/estate_models.dart';
import '../widgets/create_estate_user_sheet.dart';
import 'invite_visitor_screen.dart';
import 'property_blocks_screen.dart';
import '../../super_admin/models/super_admin_models.dart';
import '../../auth/login_screen.dart';

class EstateAdminDashboardScreen extends StatefulWidget {
  final int initialIndex;

  const EstateAdminDashboardScreen({super.key, this.initialIndex = 0});

  @override
  State<EstateAdminDashboardScreen> createState() => _EstateAdminDashboardScreenState();
}

class _EstateAdminDashboardScreenState extends State<EstateAdminDashboardScreen> {
  late int _currentIndex;

  // Residents search & filter state
  final _residentSearchController = TextEditingController();
  String _residentSearchQuery = '';
  String _selectedBlockFilter = 'All';

  // Approvals search & filter state
  final _approvalSearchController = TextEditingController();
  String _approvalSearchQuery = '';
  String _selectedApprovalFilter = 'Pending';

  // Logs search & filter state
  final _logsSearchController = TextEditingController();
  String _logsSearchQuery = '';
  String _selectedLogFilter = 'All';

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  @override
  void dispose() {
    _residentSearchController.dispose();
    _approvalSearchController.dispose();
    _logsSearchController.dispose();
    super.dispose();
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
          'Your Estate Admin account is awaiting review and activation by the Super Admin.\n\nResident onboarding and registration approvals remain locked until Emerald Court Estate is officially activated in the Super Admin oversight portal.',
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
                  '$entityName is awaiting activation from the Super Admin. Resident onboarding & registration approvals are gated until activated.',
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

  Future<void> _showCreateUserSheet(BuildContext context) async {
    if (!SuperAdminService.instance.isOrganizationActivated('Emerald Court Estate')) {
      _showActivationGatedDialog(context);
      return;
    }
    final createdName = await CreateEstateUserSheet.show(context);
    if (createdName == null || !context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Account for $createdName created successfully.'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.success,
      ),
    );
  }

  void _openIssueCode(BuildContext context) {
    if (!SuperAdminService.instance.isOrganizationActivated('Emerald Court Estate')) {
      _showActivationGatedDialog(context);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const InviteVisitorScreen(issuedByAdmin: true)),
    );
  }

  void _openStreetsAndHouses(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PropertyBlocksScreen()),
    );
  }

  Widget _buildQuickAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: OutlinedButton.icon(
        icon: Icon(icon, size: 18, color: AppColors.brandRed),
        label: Text(
          label,
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 10),
        ),
        onPressed: onTap,
      ),
    );
  }

  // One gate record: who issued the code and which officer handled it
  Widget _buildGateLogCard(EstateActivityLogModel log) {
    final Color color;
    final IconData icon;
    final String badge;
    if (log.isDenied) {
      color = AppColors.error;
      icon = Icons.block_rounded;
      badge = 'DENIED';
    } else if (log.isExit) {
      color = AppColors.neutral;
      icon = Icons.logout_rounded;
      badge = 'EXIT';
    } else {
      color = AppColors.success;
      icon = Icons.login_rounded;
      badge = log.actionType.toUpperCase();
    }

    Widget detailRow(String label, String value) {
      return Padding(
        padding: const EdgeInsets.only(top: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 82,
              child: Text(
                label,
                style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
            ),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          log.visitorName,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        log.time,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      log.tokenCode.isNotEmpty ? '$badge • ${log.tokenCode}' : badge,
                      style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 4),
                  detailRow(
                    'Visiting',
                    log.houseAddress.isNotEmpty
                        ? '${log.hostName} • ${log.houseAddress}'
                        : log.hostName,
                  ),
                  if (log.createdBy.isNotEmpty) detailRow('Created by', log.createdBy),
                  detailRow(
                    log.isDenied ? 'Denied by' : (log.isGateEvent ? 'Approved by' : 'Handled by'),
                    log.securityOfficer,
                  ),
                  if (log.note.isNotEmpty) detailRow('Reason', log.note),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- TAB 0: OVERVIEW ---
  Widget _buildOverviewTab(EstateService service) {
    final pendingApprovals = service.residents.where((r) => r.status == AccountStatus.pending).toList();
    final activePassCount = service.passes.where((p) => p.status == AccountStatus.active).length;
    final insideCount = service.passes.where((p) => p.status == AccountStatus.approved).length;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),

          if (!SuperAdminService.instance.isOrganizationActivated('Emerald Court Estate'))
            _buildPendingActivationBanner(entityName: 'Emerald Court Estate'),

          // Header Banner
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
                        'Emerald Court Estate',
                        style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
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
                              'Control Center Active • 2 Gates Live',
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
                    'Estate Admin',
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

          // Metric Counters (Overflow-proof rows of reusable StatsCards)
          Row(
            children: [
              Expanded(
                child: StatsCard(
                  label: 'Users',
                  value: '${service.userCount}',
                  trendText: 'Active',
                  subtext: 'Residents & security',
                  onTap: () => setState(() => _currentIndex = 1),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatsCard(
                  label: 'Gate Entries',
                  value: '${service.entryCount}',
                  trendText: 'View All',
                  trendColor: AppColors.success,
                  subtext: 'Issuer & gate officer',
                  onTap: () => setState(() => _currentIndex = 3),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: StatsCard(
                  label: 'Streets',
                  value: '${service.streets.length}',
                  trendText: 'Manage',
                  trendColor: AppColors.neutral,
                  subtext: 'Uploaded by admin',
                  onTap: () => _openStreetsAndHouses(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatsCard(
                  label: 'Houses',
                  value: '${service.houses.length}',
                  trendText: 'Manage',
                  trendColor: AppColors.neutral,
                  subtext: '${service.occupiedHouseCount} occupied',
                  onTap: () => _openStreetsAndHouses(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: StatsCard(
                  label: 'Inside Estate',
                  value: '$insideCount',
                  trendText: 'Live Guests',
                  trendColor: AppColors.success,
                  onTap: () => setState(() => _currentIndex = 3),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatsCard(
                  label: 'Active Passes',
                  value: '$activePassCount',
                  trendText: 'Tokens',
                  trendColor: AppColors.neutral,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Admin quick actions
          Row(
            children: [
              _buildQuickAction(
                icon: Icons.qr_code_rounded,
                label: 'Issue Code',
                onTap: () => _openIssueCode(context),
              ),
              const SizedBox(width: 10),
              _buildQuickAction(
                icon: Icons.person_add_rounded,
                label: 'Create User',
                onTap: () => _showCreateUserSheet(context),
              ),
            ],
          ),
          const SizedBox(height: 28),

          // Shortcut to the Approvals page when registrations are waiting
          if (pendingApprovals.isNotEmpty) ...[
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => setState(() => _currentIndex = 2),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.pending.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.pending.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.how_to_reg_rounded, color: AppColors.pending, size: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${pendingApprovals.length} resident registration${pendingApprovals.length == 1 ? '' : 's'} awaiting review',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Tap to open Approvals',
                              style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: AppColors.pending),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],

          // Real-time access event preview (Matching Image 3 Mockup)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'LIVE GATE ACTIVITY STREAM',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                    letterSpacing: 0.8,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
            final isEntry = !log.isDenied && !log.isExit;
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
                      color: isEntry ? AppColors.success : AppColors.brandRed,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          log.visitorName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          log.createdBy.isNotEmpty
                              ? 'By ${log.createdBy} • Gate: ${log.securityOfficer}'
                              : 'Host: ${log.hostName} • ${log.securityOfficer}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    log.time,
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

  // --- TAB 1: RESIDENTS DIRECTORY ---
  Widget _buildResidentsTab(EstateService service) {
    final filtered = service.residents.where((r) {
      final query = _residentSearchQuery.toLowerCase();
      final matchesQuery = r.fullName.toLowerCase().contains(query) ||
          r.houseNumber.toLowerCase().contains(query) ||
          r.phone.toLowerCase().contains(query);

      if (!matchesQuery) return false;

      if (_selectedBlockFilter != 'All' && r.block != _selectedBlockFilter) {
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
            controller: _residentSearchController,
            hintText: 'Search resident, unit, phone...',
            onChanged: (v) => setState(() => _residentSearchQuery = v),
            filterChips: ['All', ...service.streets],
            selectedFilter: _selectedBlockFilter,
            onFilterSelected: (b) => setState(() => _selectedBlockFilter = b),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '${filtered.length} RESIDENTS REGISTERED',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary, letterSpacing: 0.8),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                icon: const Icon(Icons.person_add_rounded, size: 16),
                label: const Text('Create User', style: TextStyle(fontSize: 12)),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  minimumSize: const Size(0, 32),
                ),
                onPressed: () => _showCreateUserSheet(context),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('No residents match your search.', style: TextStyle(color: AppColors.textMuted)))
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final resident = filtered[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          leading: CircleAvatar(
                            backgroundColor: AppColors.primaryGold.withValues(alpha: 0.12),
                            child: Text(
                              resident.fullName.isNotEmpty ? resident.fullName[0].toUpperCase() : 'R',
                              style: const TextStyle(color: AppColors.primaryGold, fontWeight: FontWeight.bold),
                            ),
                          ),
                          title: Text(resident.fullName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          subtitle: Text('${resident.block}, ${resident.houseNumber} • ${resident.phone}', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                          trailing: StatusBadge.fromStatus(resident.status),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _confirmRejectResident(BuildContext context, ResidentModel resident) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Reject Registration',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
        ),
        content: Text(
          'Reject the registration for ${resident.fullName} (${resident.block}, ${resident.houseNumber})?',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              minimumSize: const Size(80, 36),
            ),
            onPressed: () {
              EstateService.instance.rejectResident(resident.id);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Registration for ${resident.fullName} rejected.'),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: AppColors.error,
                ),
              );
            },
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }

  void _approveResident(BuildContext context, ResidentModel resident) {
    if (!SuperAdminService.instance.isOrganizationActivated('Emerald Court Estate')) {
      _showActivationGatedDialog(context);
      return;
    }
    EstateService.instance.approveResident(resident.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${resident.fullName} approved and activated.'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.success,
      ),
    );
  }

  // --- TAB 2: RESIDENT REGISTRATION APPROVALS ---
  Widget _buildApprovalsTab(EstateService service) {
    const statusForFilter = {
      'Pending': AccountStatus.pending,
      'Approved': AccountStatus.active,
      'Rejected': AccountStatus.rejected,
    };
    final pendingCount = service.residents.where((r) => r.status == AccountStatus.pending).length;

    final filtered = service.residents.where((r) {
      if (r.status != statusForFilter[_selectedApprovalFilter]) return false;
      final query = _approvalSearchQuery.toLowerCase();
      return r.fullName.toLowerCase().contains(query) ||
          r.block.toLowerCase().contains(query) ||
          r.houseNumber.toLowerCase().contains(query) ||
          r.phone.toLowerCase().contains(query);
    }).toList();

    Widget contactRow(IconData icon, String value) {
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          children: [
            Icon(icon, size: 13, color: AppColors.textMuted),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          ModernSearchBar(
            controller: _approvalSearchController,
            hintText: 'Search name, street, house, phone...',
            onChanged: (v) => setState(() => _approvalSearchQuery = v),
            filterChips: statusForFilter.keys.toList(),
            selectedFilter: _selectedApprovalFilter,
            onFilterSelected: (f) => setState(() => _selectedApprovalFilter = f),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${filtered.length} ${_selectedApprovalFilter.toUpperCase()} REGISTRATION${filtered.length == 1 ? '' : 'S'}',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary, letterSpacing: 0.8),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (pendingCount > 0) ...[
                const SizedBox(width: 8),
                StatusBadge.custom(text: '$pendingCount awaiting review', color: AppColors.pending),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.how_to_reg_outlined, size: 40, color: AppColors.textMuted),
                        const SizedBox(height: 10),
                        Text(
                          _approvalSearchQuery.isNotEmpty
                              ? 'No registrations match your search.'
                              : (_selectedApprovalFilter == 'Pending'
                                  ? 'All resident registrations reviewed.'
                                  : 'No ${_selectedApprovalFilter.toLowerCase()} registrations yet.'),
                          style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final resident = filtered[index];
                      final isPending = resident.status == AccountStatus.pending;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(14.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    radius: 18,
                                    backgroundColor: AppColors.primaryGold.withValues(alpha: 0.12),
                                    child: Text(
                                      resident.fullName.isNotEmpty ? resident.fullName[0].toUpperCase() : 'R',
                                      style: const TextStyle(color: AppColors.primaryGold, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          resident.fullName,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        contactRow(Icons.home_outlined, '${resident.block} • ${resident.houseNumber}'),
                                        contactRow(Icons.phone_outlined, resident.phone),
                                        contactRow(Icons.email_outlined, resident.email),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  resident.status == AccountStatus.active
                                      ? StatusBadge.custom(text: 'Approved', color: AppColors.success)
                                      : StatusBadge.fromStatus(resident.status),
                                ],
                              ),
                              if (isPending) ...[
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () => _confirmRejectResident(context, resident),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: AppColors.error,
                                          side: const BorderSide(color: AppColors.error),
                                          minimumSize: const Size(0, 36),
                                        ),
                                        child: const Text('Reject', style: TextStyle(fontSize: 12)),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: () => _approveResident(context, resident),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.success,
                                          minimumSize: const Size(0, 36),
                                        ),
                                        child: const Text('Approve', style: TextStyle(fontSize: 12)),
                                      ),
                                    ),
                                  ],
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

  // --- TAB 3: GATE LOGS ---
  Widget _buildLogsTab(EstateService service) {
    final filteredLogs = service.logs.where((l) {
      final query = _logsSearchQuery.toLowerCase();
      final matches = l.visitorName.toLowerCase().contains(query) ||
          l.hostName.toLowerCase().contains(query) ||
          l.createdBy.toLowerCase().contains(query) ||
          l.tokenCode.toLowerCase().contains(query) ||
          l.securityOfficer.toLowerCase().contains(query);
      if (!matches) return false;

      if (_selectedLogFilter == 'Check-In' && (l.actionType != 'Entry' || l.isDenied)) return false;
      if (_selectedLogFilter == 'Check-Out' && l.actionType != 'Exit') return false;
      if (_selectedLogFilter == 'Denied' && !l.isDenied) return false;

      return true;
    }).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          ModernSearchBar(
            controller: _logsSearchController,
            hintText: 'Search visitor, issuer, guard, code...',
            onChanged: (v) => setState(() => _logsSearchQuery = v),
            filterChips: const ['All', 'Check-In', 'Check-Out', 'Denied'],
            selectedFilter: _selectedLogFilter,
            onFilterSelected: (f) => setState(() => _selectedLogFilter = f),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'SHOWING ${filteredLogs.length} GATE RECORDS',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary, letterSpacing: 0.8),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              const Row(
                children: [
                  Icon(Icons.shield_rounded, size: 14, color: AppColors.success),
                  SizedBox(width: 4),
                  Text('Terminal Encrypted', style: TextStyle(fontSize: 11, color: AppColors.success, fontWeight: FontWeight.bold)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: filteredLogs.isEmpty
                ? const Center(child: Text('No gate logs match filter.', style: TextStyle(color: AppColors.textMuted)))
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: filteredLogs.length,
                    itemBuilder: (context, index) => _buildGateLogCard(filteredLogs[index]),
                  ),
          ),
        ],
      ),
    );
  }

  // --- TAB 4: SECURITY ROSTER ---
  Widget _buildSecurityTab() {
    final guards = EstateService.instance.securityStaff;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          const Text('Security Personnel Roster', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
          const SizedBox(height: 4),
          const Text('Active guards deployed at Emerald Court access terminals.', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              physics: const BouncingScrollPhysics(),
              itemCount: guards.length,
              itemBuilder: (context, index) {
                final g = guards[index];
                final isOnDuty = g.status == 'On Duty';

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: (isOnDuty ? AppColors.success : AppColors.neutral).withValues(alpha: 0.12),
                          child: Icon(Icons.shield_rounded, color: isOnDuty ? AppColors.success : AppColors.neutral, size: 20),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(g.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                              const SizedBox(height: 2),
                              Text('${g.terminal} • ${g.phone}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                              const SizedBox(height: 2),
                              Text(g.shift, style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted)),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: (isOnDuty ? AppColors.success : AppColors.border).withValues(alpha: isOnDuty ? 0.1 : 0.5),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: isOnDuty ? AppColors.success.withValues(alpha: 0.2) : AppColors.border),
                          ),
                          child: Text(
                            g.status,
                            style: TextStyle(
                              color: isOnDuty ? AppColors.success : AppColors.textSecondary,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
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

  // --- TAB 5: PROPERTY & SETTINGS ---
  Widget _buildSettingsTab() {
    final service = EstateService.instance;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          const Text('Estate & Property Config', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
          const SizedBox(height: 4),
          const Text('Streets and houses, broadcast announcements, and system setup.', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 18),

          // Streets overview
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'STREETS & HOUSES',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textSecondary, letterSpacing: 0.8),
              ),
              TextButton(
                onPressed: () => _openStreetsAndHouses(context),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 0),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Manage', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...service.streets.map((street) {
            final houses = service.housesOn(street);
            final occupied = houses.where((h) => service.residentsOf(h).isNotEmpty).length;
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                onTap: () => _openStreetsAndHouses(context),
                leading: const Icon(Icons.domain_rounded, color: AppColors.primaryGold),
                title: Text(street, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                subtitle: Text('${houses.length} house${houses.length == 1 ? '' : 's'}', style: const TextStyle(fontSize: 11)),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(6), border: Border.all(color: AppColors.border)),
                  child: Text('Occupied: $occupied', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.success)),
                ),
              ),
            );
          }),

          const SizedBox(height: 20),
          const Text(
            'ADMINISTRATIVE ACTIONS',
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textSecondary, letterSpacing: 0.8),
          ),
          const SizedBox(height: 8),

          ListTile(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.border)),
            tileColor: AppColors.surface,
            leading: const Icon(Icons.campaign_outlined, color: AppColors.primaryGold),
            title: const Text('Send Emergency Notice to Residents', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Notice broadcast modal opened (Mocked).'), behavior: SnackBarBehavior.floating),
              );
            },
          ),
          const SizedBox(height: 10),

          ListTile(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.border)),
            tileColor: AppColors.surface,
            leading: const Icon(Icons.lock_reset_rounded, color: AppColors.neutral),
            title: const Text('Gate Terminal Expiry & Security Rules', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () {},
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

  @override
  Widget build(BuildContext context) {
    final estateService = EstateService.instance;
    final pendingCount = estateService.residents.where((r) => r.status == AccountStatus.pending).length;

    final titles = [
      'Estate Admin Control',
      'Residents Directory',
      'Registration Approvals',
      'Gate Access Logs',
      'Security Roster',
      'Property & Settings',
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
          animation: Listenable.merge([estateService, SuperAdminService.instance]),
          builder: (context, child) {
            return IndexedStack(
              index: _currentIndex,
              children: [
                _buildOverviewTab(estateService),
                _buildResidentsTab(estateService),
                _buildApprovalsTab(estateService),
                _buildLogsTab(estateService),
                _buildSecurityTab(),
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
          const PasspointNavItem(
            icon: Icons.people_outline_rounded,
            activeIcon: Icons.people_rounded,
            label: 'Residents',
          ),
          PasspointNavItem(
            icon: Icons.how_to_reg_outlined,
            activeIcon: Icons.how_to_reg_rounded,
            label: 'Approvals',
            badgeCount: pendingCount > 0 ? pendingCount : null,
          ),
          const PasspointNavItem(
            icon: Icons.history_edu_outlined,
            activeIcon: Icons.history_edu_rounded,
            label: 'Gate Logs',
          ),
          const PasspointNavItem(
            icon: Icons.shield_outlined,
            activeIcon: Icons.shield_rounded,
            label: 'Security',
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
