import 'dart:async';

import 'package:flutter/material.dart';
import '../../../core/services/account_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/auth_flow.dart';
import '../../notifications/notification_bell_button.dart';
import '../../profile/widgets/profile_tab.dart';
import '../data/estate_api.dart';
import '../data/estate_models.dart';
import '../widgets/estate_ui.dart';
import '../widgets/visitor_pass_sheet.dart';
import 'estate_notices_screen.dart';
import 'issue_pass_screen.dart';

/// A resident's home: their visitor codes, creating new ones, who came and
/// went, and notices from the estate.
class ResidentDashboardScreen extends StatefulWidget {
  final int initialIndex;

  const ResidentDashboardScreen({super.key, this.initialIndex = 0});

  @override
  State<ResidentDashboardScreen> createState() => _ResidentDashboardScreenState();
}

class _ResidentDashboardScreenState extends State<ResidentDashboardScreen> {
  static const _filters = {
    'All': null,
    'Active': 'active',
    'Inside': 'checked_in',
    'Left': 'checked_out',
    'Expired': 'expired',
    'Revoked': 'revoked',
  };

  late int _currentIndex = widget.initialIndex;

  EstateDashboard? _dashboard;
  Object? _dashboardError;

  final _searchController = TextEditingController();
  String _search = '';
  String _filter = 'All';
  Timer? _debounce;

  /// Bumped to make the lists load again after something changed.
  int _version = 0;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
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

  /// Something changed (a code created or revoked): refresh everything.
  void _changed() {
    setState(() => _version++);
    _loadDashboard();
  }

  Future<void> _openPass(VisitorPass pass) async {
    final changed = await showVisitorPassSheet(context, pass, canManage: true);
    if (changed) _changed();
  }

  void _showPasses(String filter) => setState(() {
        _filter = filter;
        _currentIndex = 1;
      });

  // --- TAB 0: HOME ---------------------------------------------------------

  Widget _buildHomeTab() {
    final account = AccountService.instance.activeMembership;
    final firstName = AccountService.instance.user?.fullName.split(' ').first ?? '';
    final dashboard = _dashboard;
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? 'Good morning' : (hour < 17 ? 'Good afternoon' : 'Good evening');

    return RefreshIndicator(
      color: AppColors.brandRed,
      onRefresh: _loadDashboard,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border, width: 0.9),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.brandRed, width: 1.8),
                  ),
                  child: const Icon(Icons.home_rounded, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$greeting${firstName.isEmpty ? '' : ', $firstName'} 👋',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [account?.organization.name, account?.detail].whereType<String>().join(' • '),
                        style: const TextStyle(fontSize: 11.5, color: AppColors.success, fontWeight: FontWeight.bold),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionLabel('YOUR VISITORS'),
          if (dashboard == null && _dashboardError != null)
            EmptyState.error(_dashboardError!, onRetry: _loadDashboard)
          else ...[
            Row(
              children: [
                Expanded(
                  child: StatsCard(
                    label: 'Expected',
                    value: dashboard == null ? '–' : '${dashboard.activePasses}',
                    subtext: 'Codes still usable',
                    trendText: 'Active',
                    trendColor: AppColors.primaryGold,
                    onTap: () => _showPasses('Active'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatsCard(
                    label: 'Inside Now',
                    value: dashboard == null ? '–' : '${dashboard.insideNow}',
                    valueColor: AppColors.success,
                    subtext: 'Visiting right now',
                    trendText: 'Checked in',
                    trendColor: AppColors.success,
                    onTap: () => _showPasses('Inside'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: StatsCard(
                    label: 'All Codes',
                    value: dashboard == null ? '–' : '${dashboard.totalPasses}',
                    subtext: 'Every code you made',
                    trendText: 'All time',
                    trendColor: AppColors.neutral,
                    onTap: () => _showPasses('All'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatsCard(
                    label: 'Notices',
                    value: '📢',
                    subtext: 'From the estate',
                    trendText: 'Open',
                    trendColor: AppColors.brandRed,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EstateNoticesScreen())),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border, width: 0.9),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Expecting a Visitor?', style: TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
                      SizedBox(height: 4),
                      Text('Create a QR code they show at the gate.', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () => setState(() => _currentIndex = 2),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Invite', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.brandRed,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 38),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SectionLabel(
            'RECENT CODES',
            trailing: TextButton(
              onPressed: () => _showPasses('All'),
              child: const Text('View All', style: TextStyle(fontSize: 12, color: AppColors.brandRed, fontWeight: FontWeight.bold)),
            ),
          ),
          if (dashboard == null && _dashboardError == null)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator(color: AppColors.brandRed)),
            )
          else if (dashboard != null && dashboard.recentPasses.isEmpty)
            EmptyState(
              icon: Icons.style_outlined,
              title: 'No visitor codes yet',
              message: 'Codes you create for your visitors appear here.',
              actionLabel: 'Create First Code',
              onAction: () => setState(() => _currentIndex = 2),
            )
          else if (dashboard != null)
            ...dashboard.recentPasses.map((pass) => PassTile(pass: pass, onTap: () => _openPass(pass))),
        ],
      ),
    );
  }

  // --- TAB 1: PASSES -------------------------------------------------------

  Widget _buildPassesTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
          child: TextField(
            controller: _searchController,
            style: const TextStyle(color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: 'Search by visitor name or code',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _search.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _search = '');
                      },
                    ),
            ),
            onChanged: (value) {
              _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 400), () {
                if (mounted) setState(() => _search = value.trim());
              });
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: FilterChips(labels: _filters.keys.toList(), selected: _filter, onSelected: (f) => setState(() => _filter = f)),
        ),
        Expanded(
          child: PagedList<VisitorPass>(
            reloadKey: '$_filter|$_search|$_version',
            load: (page) => EstateApi.instance.passes(status: _filters[_filter], search: _search.isEmpty ? null : _search, page: page),
            empty: EmptyState(
              icon: Icons.qr_code_2_rounded,
              title: _search.isEmpty && _filter == 'All' ? 'No visitor codes yet' : 'No codes match',
              message: _search.isEmpty && _filter == 'All' ? 'Tap "Create Pass" to invite someone.' : 'Try another filter or search.',
            ),
            itemBuilder: (context, pass) => PassTile(pass: pass, onTap: () => _openPass(pass)),
          ),
        ),
      ],
    );
  }

  // --- TAB 3: ACTIVITY -----------------------------------------------------

  Widget _buildActivityTab() {
    return PagedList<GateLogEntry>(
      reloadKey: _version,
      header: const SectionLabel('WHO CAME AND WENT'),
      load: (page) => EstateApi.instance.logs(page: page),
      empty: const EmptyState(
        icon: Icons.history_rounded,
        title: 'No gate activity yet',
        message: 'When your visitors arrive or leave, it shows here.',
      ),
      itemBuilder: (context, log) => GateLogTile(log: log),
    );
  }

  // --- TAB 4: PROFILE ------------------------------------------------------

  Widget _buildProfileTab() {
    return ProfileTab(
      extra: [
        ProfileLinkCard(
          icon: Icons.campaign_rounded,
          title: 'Estate Notices',
          subtitle: 'Announcements from your estate management',
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EstateNoticesScreen())),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['Resident Portal', 'Visitor Codes', 'New Visitor Code', 'Gate Activity', 'My Profile'];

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
            _buildHomeTab(),
            _buildPassesTab(),
            IssuePassForm(
              onIssued: () {
                _changed();
                setState(() {
                  _filter = 'All';
                  _currentIndex = 1;
                });
              },
            ),
            _buildActivityTab(),
            _buildProfileTab(),
          ],
        ),
      ),
      bottomNavigationBar: PasspointBottomNavBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          // Coming back to a list: show what changed meanwhile.
          if (index != _currentIndex && (index == 0 || index == 3)) _changed();
          setState(() => _currentIndex = index);
        },
        items: const [
          PasspointNavItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'Home'),
          PasspointNavItem(icon: Icons.badge_outlined, activeIcon: Icons.badge_rounded, label: 'Passes'),
          PasspointNavItem(icon: Icons.add_circle_outline_rounded, activeIcon: Icons.add_circle_rounded, label: 'Create Pass'),
          PasspointNavItem(icon: Icons.history_rounded, activeIcon: Icons.history_edu_rounded, label: 'Activity'),
          PasspointNavItem(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: 'Profile'),
        ],
      ),
    );
  }
}
