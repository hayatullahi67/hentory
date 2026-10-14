import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../../core/constants/enums.dart';
import '../../../core/services/account_service.dart';
import '../../scanner/screens/qr_scanner_screen.dart';
import '../../scanner/widgets/manual_code_sheet.dart';
import '../models/estate_models.dart';
import '../../auth/login_screen.dart';

class EstateSecurityDashboardScreen extends StatefulWidget {
  final int initialIndex;

  const EstateSecurityDashboardScreen({super.key, this.initialIndex = 0});

  @override
  State<EstateSecurityDashboardScreen> createState() =>
      _EstateSecurityDashboardScreenState();
}

class _EstateSecurityDashboardScreenState
    extends State<EstateSecurityDashboardScreen> {
  late int _currentIndex;

  final _expectedSearchController = TextEditingController();
  String _expectedSearchQuery = '';

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  @override
  void dispose() {
    _expectedSearchController.dispose();
    super.dispose();
  }

  // Officer on duty at this terminal, recorded against every gate decision
  String get _officerName => AccountService.instance.nameForRole(
    UserRole.estateSecurity,
    fallback: 'Officer Mike Johnson',
  );

  void _showGateResult(
    BuildContext context,
    GateCheckResult result, {
    required String code,
    VisitorPassModel? pass,
  }) {
    final String message;
    switch (result) {
      case GateCheckResult.admitted:
        message = 'Visitor ${pass?.visitorName ?? ''} checked in successfully (Code: $code).';
        break;
      case GateCheckResult.notYetValid:
        message = pass?.validFrom != null
            ? 'Code $code is not valid yet. It works from ${formatPassTime(pass!.validFrom!)}.'
            : 'Code $code is not valid yet.';
        break;
      case GateCheckResult.expired:
        message = 'Code $code has expired or was revoked.';
        break;
      case GateCheckResult.alreadyUsed:
        message = 'Code $code has already been used.';
        break;
      case GateCheckResult.invalid:
        message = 'Code $code was not found.';
        break;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: result == GateCheckResult.admitted
            ? AppColors.success
            : AppColors.error,
      ),
    );
  }

  void _handleManualCodeEntry(BuildContext context) {
    ManualCodeSheet.show(
      context: context,
      onVerify: (code) {
        final service = EstateService.instance;
        final index = service.passes.indexWhere((p) => p.tokenCode == code);
        final pass = index != -1 ? service.passes[index] : null;
        final result = service.admitByCode(code, officer: _officerName);
        _showGateResult(context, result, code: code, pass: pass);
      },
    );
  }

  void _handleCheckOut(BuildContext context, VisitorPassModel pass) {
    final service = EstateService.instance;
    service.checkOutVisitor(pass.id, officer: _officerName);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Visitor ${pass.visitorName} checked out successfully.'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.success,
      ),
    );
  }

  // --- TAB 0: SCANNER & PIN TERMINAL ---
  Widget _buildTerminalTab(
    EstateService service,
    int expectedCount,
    int insideCount,
    int totalCount,
  ) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),

          // Terminal Status Card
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
                        'Main Gate - Terminal 1',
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
                              'Gate Online • Shift A (Morning)',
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
                  label: 'Expected',
                  value: '$expectedCount',
                  trendText: 'Scheduled',
                  onTap: () => setState(() => _currentIndex = 2),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatsCard(
                  label: 'Inside',
                  value: '$insideCount',
                  valueColor: AppColors.success,
                  trendText: 'On Premise',
                  trendColor: AppColors.success,
                  onTap: () => setState(() => _currentIndex = 1),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatsCard(
                  label: 'Total Today',
                  value: '$totalCount',
                  trendText: 'Admitted',
                  trendColor: AppColors.neutral,
                  onTap: () => setState(() => _currentIndex = 3),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),

          // Big High-Visibility Scan Action Buttons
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
                  'GATE ACCESS VERIFICATION',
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
                    'SCAN VISITOR QR CODE',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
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
                        builder: (_) => const QrScannerScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  icon: const Icon(Icons.pin_rounded, size: 20),
                  label: const Text(
                    'MANUAL PIN ENTRY',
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

  // --- TAB 1: INSIDE VISITORS ---
  Widget _buildInsideTab(List<VisitorPassModel> insideVisitors) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'CURRENTLY INSIDE (${insideVisitors.length})',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.8,
                ),
              ),
              const Row(
                children: [
                  Icon(Icons.circle, size: 8, color: AppColors.success),
                  SizedBox(width: 4),
                  Text(
                    'Live On-Premise',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.success,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: insideVisitors.isEmpty
                ? const Center(
                    child: Text(
                      'No active visitors on estate premises.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  )
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: insideVisitors.length,
                    itemBuilder: (context, index) {
                      final pass = insideVisitors[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(14.0),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.success.withValues(
                                    alpha: 0.1,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.person_rounded,
                                  color: AppColors.success,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      pass.visitorName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Host: ${pass.hostName} • ${pass.houseAddress}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Code: ${pass.tokenCode}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.primaryGold,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ElevatedButton(
                                onPressed: () => _handleCheckOut(context, pass),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.error,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  minimumSize: const Size(0, 32),
                                ),
                                child: const Text(
                                  'Check Out',
                                  style: TextStyle(
                                    fontSize: 11,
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

  // --- TAB 2: EXPECTED VISITORS ---
  Widget _buildExpectedTab(EstateService service) {
    final expected = service.passes.where((p) {
      if (p.status != AccountStatus.active) return false;
      final q = _expectedSearchQuery.toLowerCase();
      return p.visitorName.toLowerCase().contains(q) ||
          p.tokenCode.toLowerCase().contains(q) ||
          p.hostName.toLowerCase().contains(q);
    }).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          ModernSearchBar(
            controller: _expectedSearchController,
            hintText: 'Search expected visitor, host, code...',
            onChanged: (v) => setState(() => _expectedSearchQuery = v),
          ),
          const SizedBox(height: 16),
          Text(
            'EXPECTED VISITORS TODAY (${expected.length})',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: AppColors.textSecondary,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: expected.isEmpty
                ? const Center(
                    child: Text(
                      'No expected visitors matching search.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  )
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: expected.length,
                    itemBuilder: (context, index) {
                      final pass = expected[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(14.0),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryGold.withValues(
                                    alpha: 0.1,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.qr_code_2_rounded,
                                  color: AppColors.primaryGold,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      pass.visitorName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Visiting: ${pass.hostName} • ${pass.houseAddress}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Code: ${pass.tokenCode} • ${pass.validUntil}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.neutral,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ElevatedButton(
                                onPressed: () {
                                  final result = service.admitVisitor(
                                    pass.id,
                                    officer: _officerName,
                                  );
                                  _showGateResult(
                                    context,
                                    result,
                                    code: pass.tokenCode,
                                    pass: pass,
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.success,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  minimumSize: const Size(0, 32),
                                ),
                                child: const Text(
                                  'Admit',
                                  style: TextStyle(
                                    fontSize: 11,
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

  // --- TAB 3: SHIFT LOG ---
  Widget _buildShiftLogTab(List<EstateActivityLogModel> logs) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          const Text(
            'Terminal Shift Audit Log',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'All check-in and check-out records recorded at Main Gate.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: logs.isEmpty
                ? const Center(
                    child: Text(
                      'No activity logged this shift.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  )
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: logs.length,
                    itemBuilder: (context, index) {
                      final log = logs[index];
                      final isCheckIn = !log.isDenied && !log.isExit;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(14.0),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color:
                                      (isCheckIn
                                              ? AppColors.success
                                              : AppColors.error)
                                          .withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  isCheckIn
                                      ? Icons.login_rounded
                                      : Icons.logout_rounded,
                                  color: isCheckIn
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
                                      'Visiting: ${log.hostName} • Officer: ${log.securityOfficer}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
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
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    log.isDenied ? 'Denied' : log.actionType,
                                    style: TextStyle(
                                      color: isCheckIn
                                          ? AppColors.success
                                          : AppColors.error,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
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

  @override
  Widget build(BuildContext context) {
    final estateService = EstateService.instance;
    final insideVisitors = estateService.passes
        .where((p) => p.status == AccountStatus.approved)
        .toList();
    final expectedCount = estateService.passes
        .where((p) => p.status == AccountStatus.active)
        .length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Estate Security Terminal'),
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
          animation: estateService,
          builder: (context, child) {
            final activeExpected = estateService.passes
                .where((p) => p.status == AccountStatus.active)
                .length;
            final activeInside = estateService.passes
                .where((p) => p.status == AccountStatus.approved)
                .toList();
            final insideCount = activeInside.length;
            final totalCount = estateService.logs.length + activeExpected;

            return IndexedStack(
              index: _currentIndex,
              children: [
                _buildTerminalTab(
                  estateService,
                  activeExpected,
                  insideCount,
                  totalCount,
                ),
                _buildInsideTab(activeInside),
                _buildExpectedTab(estateService),
                _buildShiftLogTab(estateService.logs),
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
            icon: Icons.login_rounded,
            label: 'Inside',
            badgeCount: insideVisitors.isNotEmpty
                ? insideVisitors.length
                : null,
          ),
          PasspointNavItem(
            icon: Icons.pending_actions_outlined,
            activeIcon: Icons.pending_actions_rounded,
            label: 'Expected',
            badgeCount: expectedCount > 0 ? expectedCount : null,
          ),
          const PasspointNavItem(
            icon: Icons.history_edu_outlined,
            activeIcon: Icons.history_edu_rounded,
            label: 'Shift Log',
          ),
        ],
      ),
    );
  }
}
