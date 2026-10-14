import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../../core/constants/enums.dart';
import '../../../core/services/account_service.dart';
import '../models/estate_models.dart';
import '../widgets/pass_validity_fields.dart';
import '../../auth/login_screen.dart';

class ResidentDashboardScreen extends StatefulWidget {
  final int initialIndex;

  const ResidentDashboardScreen({super.key, this.initialIndex = 0});

  @override
  State<ResidentDashboardScreen> createState() =>
      _ResidentDashboardScreenState();
}

class _ResidentDashboardScreenState extends State<ResidentDashboardScreen> {
  late int _currentIndex;

  // Tab 1: Passes search & filter state
  final _searchController = TextEditingController();
  String _passSearchQuery = '';
  String _selectedPassFilter = 'All';

  // Tab 2: Invite Form state
  final _inviteFormKey = GlobalKey<FormState>();
  final _visitorNameController = TextEditingController();
  final _visitorPhoneController = TextEditingController();
  PassValidity _validity = PassValidity.defaultFor(DateTime.now());
  String _selectedPurpose = 'Personal';
  bool _isGeneratingPass = false;

  final List<String> _purposes = [
    'Personal',
    'Delivery',
    'Maintenance',
    'Event Guest',
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  @override
  void dispose() {
    _searchController.dispose();
    _visitorNameController.dispose();
    _visitorPhoneController.dispose();
    super.dispose();
  }

  void _showPassPreview(BuildContext context, VisitorPassModel pass) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  PassCard(
                    title: 'Visitor Entry Pass',
                    tokenCode: pass.tokenCode,
                    status: pass.status,
                    details: {
                      'Visitor': pass.visitorName,
                      if (pass.phone.isNotEmpty) 'Phone': pass.phone,
                      'Host': pass.hostName,
                      'Address': pass.houseAddress,
                      'Purpose': pass.purpose,
                      'Valid': pass.validUntil,
                    },
                    onShare: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Sharing pass code "${pass.tokenCode}" with ${pass.visitorName}...',
                          ),
                          behavior: SnackBarBehavior.floating,
                          backgroundColor: AppColors.primaryGold,
                        ),
                      );
                    },
                    onRevoke: () {
                      Navigator.pop(context);
                      _confirmRevoke(context, pass);
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _confirmRevoke(BuildContext context, VisitorPassModel pass) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Revoke Visitor Pass',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Text(
            'Are you sure you want to revoke the access pass for ${pass.visitorName}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                EstateService.instance.revokePass(pass.id);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Pass for ${pass.visitorName} revoked.'),
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: AppColors.error,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                minimumSize: const Size(80, 36),
              ),
              child: const Text('Revoke'),
            ),
          ],
        );
      },
    );
  }

  void _generatePassFromTab() {
    if (_inviteFormKey.currentState!.validate()) {
      setState(() => _isGeneratingPass = true);

      Future.delayed(const Duration(milliseconds: 700), () {
        if (mounted) {
          setState(() => _isGeneratingPass = false);

          final residentName = AccountService.instance.nameForRole(
            UserRole.resident,
            fallback: 'Ola Oladimeji',
          );

          final newPass = EstateService.instance.issuePass(
            visitorName: _visitorNameController.text.trim(),
            phone: _visitorPhoneController.text.trim(),
            hostName: residentName,
            houseAddress: 'Block B, House 24',
            purpose: _selectedPurpose,
            createdBy: residentName,
            createdByRole: 'Resident',
            validFrom: _validity.validFrom,
            validTo: _validity.validTo,
          );

          _visitorNameController.clear();
          _visitorPhoneController.clear();

          _showPassPreview(context, newPass);

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Access pass generated for ${newPass.visitorName}!',
              ),
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppColors.success,
            ),
          );
        }
      });
    }
  }

  // --- TAB 0: HOME ---
  Widget _buildHomeTab(EstateService service) {
    final activePasses = service.passes
        .where((p) => p.status == AccountStatus.active)
        .toList();
    final insidePasses = service.passes
        .where((p) => p.status == AccountStatus.approved)
        .toList();
    final expiredPasses = service.passes
        .where(
          (p) =>
              p.status == AccountStatus.suspended ||
              p.status == AccountStatus.rejected,
        )
        .toList();
    final totalPasses = service.passes.length;
    final recentPasses = service.passes.take(3).toList();

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),

          // Luxury Header Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border, width: 0.9),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.brandRed,
                      width: 1.8,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.brandRed.withValues(alpha: 0.2),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.person_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Good morning, Ola 👋',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
                              'Verified Resident • Emerald Court (Block B, Unit 24)',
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
                    'Resident',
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

          // Visitor Pass Activity Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text(
                'VISITOR PASS ACTIVITY',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                'Unit 24 Live',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // 4 Metric Counters (Overflow-proof 2x2 rows of user-friendly StatsCards)
          Row(
            children: [
              Expanded(
                child: StatsCard(
                  label: 'Expected Guests',
                  value: '${activePasses.length}',
                  subtext: 'Awaiting gate arrival',
                  trendText: 'Upcoming',
                  trendColor: AppColors.primaryGold,
                  onTap: () {
                    setState(() {
                      _currentIndex = 1;
                      _selectedPassFilter = 'Active';
                    });
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatsCard(
                  label: 'Inside Estate',
                  value: '${insidePasses.length}',
                  valueColor: AppColors.success,
                  subtext: 'Currently visiting',
                  trendText: 'Checked In',
                  trendColor: AppColors.success,
                  onTap: () {
                    setState(() {
                      _currentIndex = 1;
                      _selectedPassFilter = 'Checked In';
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
                  label: 'Total Passes',
                  value: '$totalPasses',
                  subtext: 'All invitations created',
                  trendText: 'All Time',
                  trendColor: AppColors.neutral,
                  onTap: () {
                    setState(() {
                      _currentIndex = 1;
                      _selectedPassFilter = 'All';
                    });
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatsCard(
                  label: 'Past Visits',
                  value: '${expiredPasses.length}',
                  subtext: 'Checked out / expired',
                  trendText: 'Completed',
                  trendColor: AppColors.textSecondary,
                  onTap: () {
                    setState(() {
                      _currentIndex = 1;
                      _selectedPassFilter = 'Expired';
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Primary Quick Action Banner (Matching Image 3 Theme)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border, width: 0.9),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Expecting a Visitor?',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Generate instant gate QR access passes in seconds.',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: () => setState(() => _currentIndex = 2),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.brandRed,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    minimumSize: const Size(0, 38),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add_rounded, size: 18),
                      SizedBox(width: 4),
                      Text(
                        'Invite',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          // Section Header: Recent Passes (Matching Image 3 Mockup)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'RECENT PASSES',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.8,
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _currentIndex = 1),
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

          if (recentPasses.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 36),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.style_outlined,
                    color: AppColors.textMuted.withValues(alpha: 0.6),
                    size: 36,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'No visitor passes generated yet.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => setState(() => _currentIndex = 2),
                    child: const Text('Create First Pass'),
                  ),
                ],
              ),
            )
          else
            ...recentPasses.map((pass) {
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      pass.status == AccountStatus.approved
                          ? Icons.check_circle_outline_rounded
                          : Icons.qr_code_2_rounded,
                      color: pass.status == AccountStatus.approved
                          ? AppColors.success
                          : AppColors.primaryGold,
                      size: 22,
                    ),
                  ),
                  title: Text(
                    pass.visitorName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    'Code: ${pass.tokenCode} • ${pass.validUntil}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      StatusBadge.fromStatus(pass.status),
                      IconButton(
                        icon: const Icon(
                          Icons.qr_code_scanner_rounded,
                          color: AppColors.primaryGold,
                          size: 20,
                        ),
                        onPressed: () => _showPassPreview(context, pass),
                        tooltip: 'View QR Pass',
                      ),
                    ],
                  ),
                ),
              );
            }),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // --- TAB 1: PASSES LIST ---
  Widget _buildPassesTab(EstateService service) {
    final passes = service.passes.where((p) {
      final query = _passSearchQuery.toLowerCase();
      final matchesQuery =
          p.visitorName.toLowerCase().contains(query) ||
          p.tokenCode.toLowerCase().contains(query) ||
          p.phone.toLowerCase().contains(query);

      if (!matchesQuery) return false;

      switch (_selectedPassFilter) {
        case 'Active':
          return p.status == AccountStatus.active;
        case 'Checked In':
          return p.status == AccountStatus.approved;
        case 'Expired':
          return p.status == AccountStatus.suspended ||
              p.status == AccountStatus.rejected;
        default:
          return true;
      }
    }).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          ModernSearchBar(
            controller: _searchController,
            hintText: 'Search visitor name, PIN code...',
            onChanged: (val) => setState(() => _passSearchQuery = val),
            filterChips: const ['All', 'Active', 'Checked In', 'Expired'],
            selectedFilter: _selectedPassFilter,
            onFilterSelected: (chip) =>
                setState(() => _selectedPassFilter = chip),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'SHOWING ${passes.length} PASSES',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textSecondary,
                    letterSpacing: 0.8,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.add_circle_rounded,
                  color: AppColors.primaryGold,
                ),
                tooltip: 'New Pass',
                onPressed: () => setState(() => _currentIndex = 2),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: passes.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search_off_rounded,
                          size: 48,
                          color: AppColors.textMuted.withValues(alpha: 0.5),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'No visitor passes match this filter.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: passes.length,
                    itemBuilder: (context, index) {
                      final pass = passes[index];
                      return PassCard(
                        title: pass.status == AccountStatus.active
                            ? 'Expected Guest'
                            : (pass.status == AccountStatus.approved
                                  ? 'Checked In'
                                  : 'Expired Pass'),
                        tokenCode: pass.tokenCode,
                        status: pass.status,
                        details: {
                          'Visitor': pass.visitorName,
                          if (pass.phone.isNotEmpty) 'Phone': pass.phone,
                          'Host': pass.hostName,
                          'Address': pass.houseAddress,
                          'Purpose': pass.purpose,
                          'Valid': pass.validUntil,
                        },
                        onShare: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Sharing pass code "${pass.tokenCode}" for ${pass.visitorName}...',
                              ),
                              behavior: SnackBarBehavior.floating,
                              backgroundColor: AppColors.primaryGold,
                            ),
                          );
                        },
                        onRevoke: () => _confirmRevoke(context, pass),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  // --- TAB 2: INVITE NEW VISITOR ---
  Widget _buildInviteTab() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Form(
        key: _inviteFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            const Text(
              'Invite New Visitor',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Create an encrypted access pass code to send to your guest.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 24),

            // Form container
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border, width: 0.9),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppTextField(
                    labelText: 'Visitor Full Name',
                    hintText: 'e.g. Samuel Adebayo',
                    controller: _visitorNameController,
                    prefixIcon: Icons.person_outline_rounded,
                    validator: (val) => val == null || val.trim().isEmpty
                        ? 'Please enter visitor name'
                        : null,
                  ),
                  const SizedBox(height: 16),

                  AppTextField(
                    labelText: 'Visitor Phone Number (Optional)',
                    hintText: '+234 800 000 0000',
                    controller: _visitorPhoneController,
                    keyboardType: TextInputType.phone,
                    prefixIcon: Icons.phone_outlined,
                  ),
                  const SizedBox(height: 16),

                  // Purpose selector
                  const Text(
                    'VISIT PURPOSE',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondary,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: _purposes.map((purpose) {
                      final isSelected = _selectedPurpose == purpose;
                      return ChoiceChip(
                        label: Text(purpose),
                        selected: isSelected,
                        selectedColor: AppColors.primaryGold.withValues(
                          alpha: 0.15,
                        ),
                        backgroundColor: AppColors.background,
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
                          width: isSelected ? 1.2 : 0.8,
                        ),
                        onSelected: (val) {
                          if (val) setState(() => _selectedPurpose = purpose);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  PassValidityFields(
                    dateLabel: 'Expected Date',
                    initialValue: _validity,
                    onChanged: (value) => _validity = value,
                  ),
                  const SizedBox(height: 24),

                  AppButton(
                    text: 'Generate Gate Access Pass',
                    icon: Icons.qr_code_rounded,
                    isLoading: _isGeneratingPass,
                    onPressed: _generatePassFromTab,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  // --- TAB 3: ACTIVITY / LOGS ---
  Widget _buildActivityTab(EstateService service) {
    final logs = service.logs;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          const Text(
            'Gate Access History',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Real-time check-in and check-out logs for Block B Unit 24.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: logs.isEmpty
                ? const Center(
                    child: Text(
                      'No entry activity recorded today.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  )
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: logs.length,
                    itemBuilder: (context, index) {
                      final log = logs[index];
                      final isSuccess = !log.isDenied && !log.isExit;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(14.0),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color:
                                      (isSuccess
                                              ? AppColors.success
                                              : AppColors.error)
                                          .withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  isSuccess
                                      ? Icons.login_rounded
                                      : Icons.logout_rounded,
                                  color: isSuccess
                                      ? AppColors.success
                                      : AppColors.error,
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      log.visitorName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Gate Terminal • ${log.securityOfficer}',
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    log.time,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          (isSuccess
                                                  ? AppColors.success
                                                  : AppColors.error)
                                              .withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      log.isDenied ? 'Denied' : log.actionType,
                                      style: TextStyle(
                                        color: isSuccess
                                            ? AppColors.success
                                            : AppColors.error,
                                        fontSize: 9.5,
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

  // --- TAB 4: PROFILE & SETTINGS ---
  Widget _buildProfileTab() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),

          // Profile Header Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: AppColors.primaryGold.withValues(
                    alpha: 0.12,
                  ),
                  child: const Text(
                    'OO',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryGold,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Ola Oladimeji',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'ola@passpoint.com • +234 803 111 2222',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.success.withValues(alpha: 0.2),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.verified_rounded,
                        color: AppColors.success,
                        size: 14,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Verified Resident',
                        style: TextStyle(
                          color: AppColors.success,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Account Switcher Card (Facebook/Instagram Style)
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
                        'Switch between Resident, Admin, or School profiles',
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
          const SizedBox(height: 20),

          // Household Details
          const Text(
            'HOUSEHOLD ASSIGNMENT',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: AppColors.textSecondary,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                _buildProfileItem(
                  icon: Icons.domain_rounded,
                  title: 'Estate',
                  value: 'Emerald Court Estate',
                ),
                const Divider(color: AppColors.border, height: 20),
                _buildProfileItem(
                  icon: Icons.home_work_rounded,
                  title: 'Unit Address',
                  value: 'Block B, House 24',
                ),
                const Divider(color: AppColors.border, height: 20),
                _buildProfileItem(
                  icon: Icons.shield_outlined,
                  title: 'Gatehouse Duty Line',
                  value: '+234 800 000 1111',
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Actions
          AppButton(
            text: 'Sign Out of Account',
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

  Widget _buildProfileItem({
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
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final estateService = EstateService.instance;

    final titles = [
      'Resident Portal',
      'Visitor Passes',
      'New Pass',
      'Activity Log',
      'My Profile',
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_currentIndex]),
        centerTitle: true,
        actions: [
          const AccountSwitchAppBarButton(),
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('No unread gate notifications.'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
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
          animation: estateService,
          builder: (context, child) {
            return IndexedStack(
              index: _currentIndex,
              children: [
                _buildHomeTab(estateService),
                _buildPassesTab(estateService),
                _buildInviteTab(),
                _buildActivityTab(estateService),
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
            icon: Icons.home_outlined,
            activeIcon: Icons.home_rounded,
            label: 'Home',
          ),
          PasspointNavItem(
            icon: Icons.badge_outlined,
            activeIcon: Icons.badge_rounded,
            label: 'Passes',
          ),
          PasspointNavItem(
            icon: Icons.add_circle_outline_rounded,
            activeIcon: Icons.add_circle_rounded,
            label: 'New Pass',
          ),
          PasspointNavItem(
            icon: Icons.history_rounded,
            activeIcon: Icons.history_edu_rounded,
            label: 'Activity',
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
