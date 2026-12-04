import 'package:flutter/material.dart';
import '../../../core/services/account_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/code_scanner_screen.dart';
import '../../../core/widgets/period_log_view.dart';
import '../../../core/widgets/stats_charts.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/auth_flow.dart';
import '../../notifications/notification_bell_button.dart';
import '../../profile/widgets/profile_tab.dart';
import '../data/estate_api.dart';
import '../data/estate_models.dart';
import '../widgets/estate_ui.dart';
import '../widgets/gate_check.dart';
import '../widgets/visitor_pass_sheet.dart';
import 'estate_notices_screen.dart';

/// The security officer's gate terminal: scan or type a visitor's code, see
/// who is inside and who is expected, check visitors out, and the log of
/// everything that happened at the gate.
class EstateSecurityDashboardScreen extends StatefulWidget {
  const EstateSecurityDashboardScreen({super.key});

  @override
  State<EstateSecurityDashboardScreen> createState() => _EstateSecurityDashboardScreenState();
}

class _EstateSecurityDashboardScreenState extends State<EstateSecurityDashboardScreen> {
  static const _logFilters = {
    'All': (null, null),
    'Entries': ('entry', 'success'),
    'Exits': ('exit', 'success'),
    'Refused': (null, 'denied'),
  };

  int _currentIndex = 0;
  EstateDashboard? _dashboard;
  Object? _dashboardError;
  int _version = 0;
  String _logFilter = 'All';
  final Set<int> _checkingOut = {};

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    try {
      final dashboard = await EstateApi.instance.dashboard();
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

  void _changed() {
    setState(() => _version++);
    _loadDashboard();
  }

  Future<void> _scan() async {
    final code = await scanCode(context);
    if (code == null || !mounted) return;
    if (await runGateCheck(context, code)) _changed();
  }

  Future<void> _typeCode() async {
    final controller = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enter Visitor Code'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(hintText: 'e.g. 2155372'),
          onSubmitted: (value) => Navigator.pop(context, value),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(context, controller.text), child: const Text('Check Code')),
        ],
      ),
    );
    if (code == null || code.trim().isEmpty || !mounted) return;
    if (await runGateCheck(context, code)) _changed();
  }

  /// Checking a visitor out without their exit code: the officer must say
  /// why. The reason goes in the gate log and to the resident.
  Future<String?> _askCheckOutReason(VisitorPass pass) async {
    const reasons = ['Resident not answering', 'Resident not at home', 'Leaving with the resident', 'Emergency'];
    const other = 'Other reason…';
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Text(
                '${pass.visitorName} has no exit code',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                'Why are you letting them out without one? The resident will be told.',
                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
            ),
            for (final reason in [...reasons, other])
              ListTile(
                title: Text(reason, style: const TextStyle(color: AppColors.textPrimary)),
                onTap: () => Navigator.pop(context, reason),
              ),
          ],
        ),
      ),
    );
    if (picked != other || !mounted) return picked;

    final controller = TextEditingController();
    final typed = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reason'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 100,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Why is the visitor leaving without an exit code?'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Check Out')),
        ],
      ),
    );
    controller.dispose();
    if (typed == null) return null;
    if (typed.length < 3) {
      if (mounted) showErrorSnack(context, 'Type a short reason, e.g. "Resident not answering".');
      return null;
    }
    return typed;
  }

  Future<void> _checkOut(VisitorPass pass) async {
    final reason = await _askCheckOutReason(pass);
    if (reason == null || !mounted) return;
    setState(() => _checkingOut.add(pass.id));
    try {
      final message = await EstateApi.instance.checkOut(pass.id, reason: reason);
      if (!mounted) return;
      showSuccessSnack(context, message);
      _changed();
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _checkingOut.remove(pass.id));
    }
  }

  // --- TAB 0: TERMINAL -----------------------------------------------------

  Widget _buildTerminalTab() {
    final dashboard = _dashboard;
    final officer = AccountService.instance.user?.fullName ?? '';
    final estate = AccountService.instance.activeMembership?.organization.name ?? '';
    String value(int Function(EstateDashboard) of) => dashboard == null ? '–' : '${of(dashboard)}';

    return RefreshIndicator(
      color: AppColors.brandRed,
      onRefresh: _loadDashboard,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(Icons.shield_rounded, color: AppColors.brandRed, size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(officer, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary)),
                      const SizedBox(height: 2),
                      Text('On duty • $estate', style: const TextStyle(fontSize: 12, color: AppColors.success, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (dashboard == null && _dashboardError != null) ...[
            EmptyState.error(_dashboardError!, onRetry: _loadDashboard),
            const SizedBox(height: 18),
          ] else ...[
            Row(
              children: [
                Expanded(
                  child: StatsCard(
                    label: 'Expected',
                    value: value((d) => d.expected),
                    subtext: 'Codes still usable',
                    onTap: () => setState(() => _currentIndex = 2),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatsCard(
                    label: 'Inside Now',
                    value: value((d) => d.insideNow),
                    valueColor: AppColors.success,
                    subtext: 'Visitors in the estate',
                    onTap: () => setState(() => _currentIndex = 1),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: StatsCard(
                    label: 'Let In Today',
                    value: value((d) => d.admittedToday),
                    subtext: 'Since midnight',
                    onTap: () => setState(() {
                      _logFilter = 'Entries';
                      _currentIndex = 3;
                    }),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatsCard(
                    label: 'Refused Today',
                    value: value((d) => d.deniedToday),
                    valueColor: AppColors.error,
                    subtext: 'Codes turned away',
                    onTap: () => setState(() {
                      _logFilter = 'Refused';
                      _currentIndex = 3;
                    }),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
          ],
          SizedBox(
            height: 140,
            child: ElevatedButton(
              onPressed: _scan,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brandRed,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.qr_code_scanner_rounded, size: 52),
                  SizedBox(height: 10),
                  Text('Scan QR Code', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _typeCode,
            icon: const Icon(Icons.keyboard_rounded, color: AppColors.brandRed),
            label: const Text('Input Code', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.border),
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Every check, entry and refusal is recorded with your name.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          DatedActivityChartCard<GateLogEntry>(
            title: 'Gate Activity Statistics',
            reloadKey: _version,
            load: (page) => EstateApi.instance.logs(page: page),
            timeOf: (log) => log.time,
            buildBars: (items) => [
              BarDatum(label: 'Entries', value: items.where((l) => !l.isDenied && !l.isExit).length, color: AppColors.success),
              BarDatum(label: 'Exits', value: items.where((l) => !l.isDenied && l.isExit).length, color: AppColors.pending),
              BarDatum(label: 'Refused', value: items.where((l) => l.isDenied).length, color: AppColors.error),
            ],
          ),
        ],
      ),
    );
  }

  // --- TAB 1: INSIDE -------------------------------------------------------

  Widget _buildInsideTab() {
    return PagedList<VisitorPass>(
      reloadKey: _version,
      header: const SectionLabel('VISITORS INSIDE THE ESTATE'),
      load: (page) => EstateApi.instance.passes(status: 'checked_in', page: page),
      empty: const EmptyState(icon: Icons.groups_outlined, title: 'Nobody inside', message: 'Visitors you let in appear here until they leave.'),
      itemBuilder: (context, pass) => PassTile(
        pass: pass,
        showHouse: true,
        onTap: () => showVisitorPassSheet(context, pass),
        trailing: _checkingOut.contains(pass.id)
            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.brandRed))
            : TextButton(
                onPressed: () => _checkOut(pass),
                child: const Text('Check Out', style: TextStyle(color: AppColors.brandRed, fontWeight: FontWeight.bold)),
              ),
      ),
    );
  }

  // --- TAB 2: EXPECTED -----------------------------------------------------

  Widget _buildExpectedTab() {
    return PagedList<VisitorPass>(
      reloadKey: _version,
      header: const SectionLabel('VISITORS EXPECTED'),
      load: (page) => EstateApi.instance.passes(status: 'active', page: page),
      empty: const EmptyState(icon: Icons.event_available_outlined, title: 'Nobody expected', message: 'Codes residents create appear here.'),
      itemBuilder: (context, pass) {
        final early = pass.notYetValidAt(DateTime.now());
        return PassTile(
          pass: pass,
          showHouse: true,
          onTap: () => showVisitorPassSheet(context, pass),
          trailing: early ? StatusBadge.custom(text: 'Later', color: AppColors.pending) : null,
        );
      },
    );
  }

  // --- TAB 3: SHIFT LOG ----------------------------------------------------

  Widget _buildLogTab() {
    final (action, result) = _logFilters[_logFilter]!;
    return PeriodLogView<GateLogEntry>(
      reloadKey: '$_logFilter|$_version',
      load: (page) => EstateApi.instance.logs(action: action, result: result, page: page),
      timeOf: (log) => log.time,
      filterRow: FilterChips(
        labels: _logFilters.keys.toList(),
        selected: _logFilter,
        onSelected: (f) => setState(() => _logFilter = f),
      ),
      buildStats: (items) => [
        PeriodStat('In', items.where((l) => !l.isDenied && !l.isExit).length, AppColors.success),
        PeriodStat('Out', items.where((l) => !l.isDenied && l.isExit).length, AppColors.textSecondary),
        PeriodStat('Refused', items.where((l) => l.isDenied).length, AppColors.error),
      ],
      emptyTitle: 'Nothing recorded',
      itemBuilder: (context, log) => GateLogTile(log: log),
    );
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['Gate Terminal', 'Inside Estate', 'Expected Visitors', 'Gate Log', 'My Profile'];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_currentIndex]),
        centerTitle: true,
        actions: [
          const NotificationBellButton(),
          const AccountSwitchAppBarButton(),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout_rounded, color: AppColors.error),
            onPressed: () => signOut(context),
          ),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _currentIndex,
          children: [
            _buildTerminalTab(),
            _buildInsideTab(),
            _buildExpectedTab(),
            _buildLogTab(),
            ProfileTab(
              extra: [
                ProfileLinkCard(
                  icon: Icons.campaign_rounded,
                  title: 'Estate Notices',
                  subtitle: 'Announcements from the estate management',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EstateNoticesScreen())),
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
          const PasspointNavItem(icon: Icons.qr_code_scanner_outlined, activeIcon: Icons.qr_code_scanner_rounded, label: 'Terminal'),
          PasspointNavItem(
            icon: Icons.groups_outlined,
            activeIcon: Icons.groups_rounded,
            label: 'Inside',
            badgeCount: (_dashboard?.insideNow ?? 0) > 0 ? _dashboard!.insideNow : null,
          ),
          const PasspointNavItem(icon: Icons.event_available_outlined, activeIcon: Icons.event_available_rounded, label: 'Expected'),
          const PasspointNavItem(icon: Icons.receipt_long_outlined, activeIcon: Icons.receipt_long_rounded, label: 'Log'),
          const PasspointNavItem(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: 'Profile'),
        ],
      ),
    );
  }
}
