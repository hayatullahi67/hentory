import 'dart:async';

import 'package:flutter/material.dart';
import '../../../core/services/account_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/code_scanner_screen.dart';
import '../../../core/widgets/period_log_view.dart';
import '../../../core/widgets/stats_charts.dart';
import '../../../core/widgets/widgets.dart';
import '../../notifications/notification_bell_button.dart';
import '../../profile/widgets/profile_tab.dart';
import '../data/school_api.dart';
import '../data/school_models.dart';
import '../widgets/school_gate_check.dart';
import '../widgets/school_ui.dart';
import 'school_notices_screen.dart';

/// The school gate terminal: scan a student's card when they arrive (or
/// leave on their own or by bus) and a pickup pass when someone collects a
/// child; today's pickup passes; and the gate log.
class SchoolSecurityDashboardScreen extends StatefulWidget {
  const SchoolSecurityDashboardScreen({super.key});

  @override
  State<SchoolSecurityDashboardScreen> createState() => _SchoolSecurityDashboardScreenState();
}

class _SchoolSecurityDashboardScreenState extends State<SchoolSecurityDashboardScreen> {
  static const _logFilters = {'All': (null, null), 'Arrivals': ('arrival', 'success'), 'Releases': ('release', 'success'), 'Refused': (null, 'denied')};

  int _currentIndex = 0;
  int _version = 0;
  SchoolDashboard? _dashboard;
  Object? _dashboardError;
  String _logFilter = 'All';
  String _logSearch = '';
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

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

  void _changed() {
    setState(() => _version++);
    _loadDashboard();
  }

  Future<void> _check(String? code) async {
    if (code == null || code.trim().isEmpty || !mounted) return;
    if (await runSchoolGateCheck(context, code)) _changed();
  }

  Future<void> _typeCode() async {
    final controller = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enter a Code'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(hintText: 'Student card or pickup code'),
          onSubmitted: (value) => Navigator.pop(context, value),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(context, controller.text), child: const Text('Check')),
        ],
      ),
    );
    await _check(code);
  }

  Widget _buildTerminalTab() {
    final dashboard = _dashboard;
    String n(String key) => dashboard == null ? '–' : '${dashboard.count(key)}';
    return RefreshIndicator(
      color: AppColors.brandRed,
      onRefresh: _loadDashboard,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
            child: Row(
              children: [
                const Icon(Icons.verified_user_rounded, color: AppColors.brandRed, size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(AccountService.instance.user?.fullName ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text('On duty • ${AccountService.instance.activeMembership?.organization.name ?? ''}',
                          style: const TextStyle(fontSize: 12, color: AppColors.success, fontWeight: FontWeight.w600)),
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
                Expanded(child: StatsCard(label: 'On Campus', value: n('onCampus'), valueColor: AppColors.success, subtext: 'Students at school')),
                const SizedBox(width: 10),
                Expanded(child: StatsCard(label: 'Arrived Today', value: n('arrivedToday'), subtext: 'Scanned in')),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: StatsCard(label: 'Released Today', value: n('releasedToday'), subtext: 'Gone home')),
                const SizedBox(width: 10),
                Expanded(
                  child: StatsCard(
                    label: 'Pickup Passes',
                    value: n('activePickupPasses'),
                    subtext: 'Active now',
                    onTap: () => setState(() => _currentIndex = 1),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
          ],
          SizedBox(
            height: 140,
            child: ElevatedButton(
              onPressed: () async => _check(await scanCode(context, title: 'Scan Card or Pickup Pass')),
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
                  Text('Scan Card or Pickup Pass', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _typeCode,
            icon: const Icon(Icons.keyboard_rounded, color: AppColors.brandRed),
            label: const Text('Input Code', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52), side: const BorderSide(color: AppColors.border)),
          ),
          const SizedBox(height: 14),
          const Text(
            'Arriving: scan the student card. Going home: scan the pickup pass (or the card, for students allowed to leave alone or by bus).',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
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

  Widget _buildLogTab() {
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
      emptyTitle: 'Nothing recorded',
      itemBuilder: (context, log) => SchoolGateLogTile(log: log),
    );
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['School Gate', 'Pickup Passes', 'Gate Log', 'My Profile'];
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_currentIndex]),
        centerTitle: true,
        actions: const [NotificationBellButton(), AccountSwitchAppBarButton()],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _currentIndex,
          children: [
            _buildTerminalTab(),
            PagedList<PickupPass>(
              reloadKey: _version,
              header: const SectionLabel('ACTIVE PICKUP PASSES'),
              load: (page) => SchoolApi.instance.pickupPasses(status: 'active', page: page),
              empty: const EmptyState(icon: Icons.qr_code_2_rounded, title: 'No active pickup passes', message: 'Passes parents create appear here.'),
              itemBuilder: (context, pass) => PickupPassTile(pass: pass, onTap: () => showPickupPassSheet(context, pass)),
            ),
            _buildLogTab(),
            ProfileTab(
              extra: [
                ProfileLinkCard(
                  icon: Icons.campaign_rounded,
                  title: 'School Alerts',
                  subtitle: 'Alerts and notices from the school',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SchoolNoticesScreen())),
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
        items: const [
          PasspointNavItem(icon: Icons.qr_code_scanner_outlined, activeIcon: Icons.qr_code_scanner_rounded, label: 'Terminal'),
          PasspointNavItem(icon: Icons.qr_code_2_outlined, activeIcon: Icons.qr_code_2_rounded, label: 'Pickups'),
          PasspointNavItem(icon: Icons.receipt_long_outlined, activeIcon: Icons.receipt_long_rounded, label: 'Log'),
          PasspointNavItem(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: 'Profile'),
        ],
      ),
    );
  }
}
