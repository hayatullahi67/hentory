import 'dart:async';

import 'package:flutter/material.dart';
import '../../../core/services/account_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/stats_charts.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/auth_flow.dart';
import '../../notifications/notification_bell_button.dart';
import '../../profile/widgets/profile_tab.dart';
import '../data/estate_api.dart';
import '../data/estate_models.dart';
import '../widgets/create_estate_user_sheet.dart';
import '../widgets/estate_ui.dart';
import '../widgets/visitor_pass_sheet.dart';
import 'estate_notices_screen.dart';
import 'issue_pass_screen.dart';
import 'streets_houses_screen.dart';

/// The estate admin's console: numbers for the whole estate, residents,
/// approvals, the full gate log (who issued each code and which officer
/// handled it), the security team, and estate settings.
class EstateAdminDashboardScreen extends StatefulWidget {
  const EstateAdminDashboardScreen({super.key});

  @override
  State<EstateAdminDashboardScreen> createState() => _EstateAdminDashboardScreenState();
}

class _EstateAdminDashboardScreenState extends State<EstateAdminDashboardScreen> {
  static const _memberFilters = {'Active': 'active', 'Suspended': 'suspended', 'Rejected': 'rejected'};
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

  String _residentFilter = 'Active';
  String _residentSearch = '';
  String _logFilter = 'All';
  String _logSearch = '';
  Timer? _debounce;

  List<EstateMember>? _pending;
  List<ChangeRequest>? _changeRequests;
  Object? _approvalsError;
  final Set<int> _deciding = {};

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    await Future.wait([_loadDashboard(), _loadApprovals()]);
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

  Future<void> _loadApprovals() async {
    try {
      final results = await Future.wait([EstateApi.instance.pendingRegistrations(), EstateApi.instance.changeRequests()]);
      if (mounted) {
        setState(() {
          _pending = results[0] as List<EstateMember>;
          _changeRequests = results[1] as List<ChangeRequest>;
          _approvalsError = null;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _approvalsError = error);
    }
  }

  void _changed() {
    setState(() => _version++);
    _refresh();
  }

  void _debounced(void Function() apply) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) setState(apply);
    });
  }

  Future<void> _open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    _changed();
  }

  Future<void> _createUser({bool security = false}) async {
    if (await showCreateEstateUserSheet(context, security: security)) _changed();
  }

  // ---------------------------------------------------------------------------
  // Approvals and member actions
  // ---------------------------------------------------------------------------

  Future<void> _review(EstateMember member, String status) async {
    if (status != 'active') {
      final verb = status == 'rejected' ? 'Reject' : 'Suspend';
      final sure = await confirmAction(
        context,
        title: '$verb ${member.fullName}?',
        message: status == 'rejected'
            ? 'Their registration will be refused and they will be told.'
            : 'They will be signed out and cannot use this estate account until you reactivate it.',
        confirmLabel: verb,
      );
      if (!sure) return;
    }
    setState(() => _deciding.add(member.id));
    try {
      await EstateApi.instance.reviewRegistration(member.id, status);
      if (!mounted) return;
      showSuccessSnack(
        context,
        switch (status) {
          'active' => '${member.fullName} is approved and can now sign in.',
          'rejected' => '${member.fullName}\'s registration was rejected.',
          _ => '${member.fullName} was suspended.',
        },
      );
      _changed();
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _deciding.remove(member.id));
    }
  }

  Future<void> _decideChange(ChangeRequest request, bool approve) async {
    setState(() => _deciding.add(-request.membershipId));
    try {
      await EstateApi.instance.decideChangeRequest(request.membershipId, approve: approve);
      if (!mounted) return;
      showSuccessSnack(context, approve ? '${request.fullName} has moved to ${request.to}.' : 'The move was refused.');
      _changed();
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _deciding.remove(-request.membershipId));
    }
  }

  Future<void> _memberDetails(EstateMember member) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.brandRed.withValues(alpha: 0.15),
                    child: Text(member.initials, style: const TextStyle(color: AppColors.brandRed, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(member.fullName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        Text(member.roleLabel, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
                      ],
                    ),
                  ),
                  _statusBadge(member.status),
                ],
              ),
              const SizedBox(height: 16),
              _detail(Icons.alternate_email_rounded, member.email),
              if (member.phone != null) _detail(Icons.phone_android_rounded, member.phone!),
              if (member.house != null) _detail(Icons.home_outlined, member.house!.label),
              if (member.assignedGate != null) _detail(Icons.door_front_door_outlined, member.assignedGate!),
              if (member.shift != null) _detail(Icons.schedule_rounded, member.shift!),
              _detail(Icons.login_rounded, member.lastLoginAt == null ? 'Never signed in' : 'Last sign-in ${formatMoment(member.lastLoginAt!)}'),
              const SizedBox(height: 16),
              if (member.isSecurity && member.status == 'active')
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _editPosting(member);
                  },
                  icon: const Icon(Icons.edit_location_alt_rounded),
                  label: const Text('Change Gate or Shift'),
                ),
              const SizedBox(height: 8),
              if (member.status == 'active')
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _review(member, 'suspended');
                  },
                  icon: const Icon(Icons.pause_circle_outline_rounded, color: AppColors.error),
                  label: const Text('Suspend', style: TextStyle(color: AppColors.error)),
                  style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.error)),
                )
              else if (member.status == 'suspended' || member.status == 'rejected' || member.status == 'pending')
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _review(member, 'active');
                  },
                  icon: const Icon(Icons.check_circle_outline_rounded),
                  label: Text(member.status == 'suspended' ? 'Reactivate' : 'Approve'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editPosting(EstateMember member) async {
    final gate = TextEditingController(text: member.assignedGate ?? '');
    final shift = TextEditingController(text: member.shift ?? '');
    final save = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Post ${member.fullName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: gate, decoration: const InputDecoration(labelText: 'Gate', hintText: 'e.g. Main Gate')),
            const SizedBox(height: 10),
            TextField(controller: shift, decoration: const InputDecoration(labelText: 'Shift', hintText: 'e.g. Night 7pm – 7am')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
    if (save != true) return;
    try {
      await EstateApi.instance.postSecurity(member.id, gate: gate.text, shift: shift.text);
      if (!mounted) return;
      showSuccessSnack(context, '${member.fullName}\'s posting was updated.');
      _changed();
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    }
  }

  // ---------------------------------------------------------------------------
  // Tabs
  // ---------------------------------------------------------------------------

  Widget _buildOverviewTab() {
    final dashboard = _dashboard;
    final estate = AccountService.instance.activeMembership?.organization.name ?? 'Your estate';
    final waiting = (dashboard?.pendingApprovals ?? 0) + (dashboard?.pendingChangeRequests ?? 0);
    String n(int Function(EstateDashboard) of) => dashboard == null ? '–' : '${of(dashboard)}';

    return RefreshIndicator(
      color: AppColors.brandRed,
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Text(estate, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
          const SizedBox(height: 2),
          const Text('Estate overview', style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
          const SizedBox(height: 16),
          if (waiting > 0) ...[
            Material(
              color: AppColors.pending.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              child: ListTile(
                onTap: () => setState(() => _currentIndex = 2),
                leading: const Icon(Icons.how_to_reg_rounded, color: AppColors.pending),
                title: Text(
                  '$waiting request${waiting == 1 ? '' : 's'} waiting for you',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.pending),
                ),
                subtitle: const Text('New registrations and house moves', style: TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.pending),
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (dashboard == null && _dashboardError != null)
            EmptyState.error(_dashboardError!, onRetry: _refresh)
          else ...[
            Row(
              children: [
                Expanded(
                  child: StatsCard(
                    label: 'Users',
                    value: n((d) => d.users),
                    subtext: dashboard == null ? null : '${dashboard.residents} residents • ${dashboard.security} portal',
                    onTap: () => setState(() => _currentIndex = 1),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatsCard(
                    label: 'Gate Entries',
                    value: n((d) => d.entriesToday),
                    subtext: dashboard == null ? 'Today' : 'Today • ${dashboard.entriesTotal} in total',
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
                    value: n((d) => d.streets),
                    subtext: 'Added by you',
                    onTap: () => _open(const StreetsHousesScreen()),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatsCard(
                    label: 'Houses',
                    value: n((d) => d.houses),
                    subtext: dashboard == null ? null : '${dashboard.occupiedHouses} occupied',
                    onTap: () => _open(const StreetsHousesScreen()),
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
                    value: n((d) => d.insideNow),
                    valueColor: AppColors.success,
                    subtext: 'Visitors right now',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatsCard(
                    label: 'Active Codes',
                    value: n((d) => d.activePasses),
                    subtext: dashboard == null ? null : '${dashboard.deniedToday} refused today',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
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
          const SizedBox(height: 22),
          const SectionLabel('QUICK ACTIONS'),
          Row(
            children: [
              Expanded(child: _quickAction(Icons.qr_code_2_rounded, 'Issue Code', () => _open(const IssuePassScreen()))),
              const SizedBox(width: 10),
              Expanded(child: _quickAction(Icons.person_add_alt_1_rounded, 'Create User', () => _createUser())),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _quickAction(Icons.add_road_rounded, 'Streets & Houses', () => _open(const StreetsHousesScreen()))),
              const SizedBox(width: 10),
              Expanded(child: _quickAction(Icons.campaign_rounded, 'Notices', () => _open(const EstateNoticesScreen(canManage: true)))),
            ],
          ),
          const SizedBox(height: 24),
          SectionLabel(
            'RECENT VISITOR CODES',
            trailing: TextButton(
              onPressed: () => setState(() => _currentIndex = 3),
              child: const Text('Gate Log', style: TextStyle(fontSize: 12, color: AppColors.brandRed, fontWeight: FontWeight.bold)),
            ),
          ),
          if (dashboard != null && dashboard.recentPasses.isEmpty)
            const EmptyState(icon: Icons.qr_code_2_rounded, title: 'No visitor codes yet', message: 'Codes created by residents and by you appear here.')
          else if (dashboard != null)
            ...dashboard.recentPasses.map(
              (pass) => PassTile(
                pass: pass,
                showHouse: true,
                onTap: () async {
                  if (await showVisitorPassSheet(context, pass, canManage: true)) _changed();
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _quickAction(IconData icon, String label, VoidCallback onTap) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AppColors.border)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          child: Column(
            children: [
              Icon(icon, color: AppColors.brandRed, size: 26),
              const SizedBox(height: 8),
              Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5), textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }

  Widget _memberTile(EstateMember member, {Widget? trailing}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: () => _memberDetails(member),
        leading: CircleAvatar(
          backgroundColor: AppColors.brandRed.withValues(alpha: 0.13),
          child: Text(member.initials, style: const TextStyle(color: AppColors.brandRed, fontWeight: FontWeight.bold)),
        ),
        title: Text(member.fullName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(
          member.isSecurity
              ? [member.assignedGate ?? 'No gate set', member.shift ?? 'No shift set'].join(' • ')
              : (member.house?.label ?? member.email),
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        trailing: trailing ?? _statusBadge(member.status),
      ),
    );
  }

  Widget _detail(IconData icon, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Icon(icon, size: 17, color: AppColors.textSecondary),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5, color: AppColors.textPrimary))),
          ],
        ),
      );

  Widget _statusBadge(String status) {
    final color = switch (status) {
      'active' => AppColors.success,
      'pending' => AppColors.pending,
      _ => AppColors.error,
    };
    return StatusBadge.custom(text: status[0].toUpperCase() + status.substring(1), color: color);
  }

  Widget _searchField(String hint, ValueChanged<String> onChanged) {
    return TextField(
      style: const TextStyle(color: AppColors.textPrimary),
      decoration: InputDecoration(hintText: hint, prefixIcon: const Icon(Icons.search_rounded)),
      onChanged: onChanged,
    );
  }

  Widget _buildResidentsTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
          child: _searchField('Search name, email, phone or house', (v) => _debounced(() => _residentSearch = v.trim())),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: FilterChips(
            labels: _memberFilters.keys.toList(),
            selected: _residentFilter,
            onSelected: (f) => setState(() => _residentFilter = f),
          ),
        ),
        Expanded(
          child: PagedList<EstateMember>(
            reloadKey: '$_residentFilter|$_residentSearch|$_version',
            load: (page) => EstateApi.instance.members(
              role: 'resident',
              status: _memberFilters[_residentFilter],
              search: _residentSearch.isEmpty ? null : _residentSearch,
              page: page,
            ),
            header: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: OutlinedButton.icon(
                onPressed: () => _createUser(),
                icon: const Icon(Icons.person_add_alt_1_rounded, color: AppColors.brandRed),
                label: const Text('Create a resident', style: TextStyle(color: AppColors.textPrimary)),
              ),
            ),
            empty: const EmptyState(icon: Icons.people_outline_rounded, title: 'No residents here', message: 'Residents who sign up or that you create appear here.'),
            itemBuilder: (context, member) => _memberTile(member),
          ),
        ),
      ],
    );
  }

  Widget _buildApprovalsTab() {
    final pending = _pending;
    final changes = _changeRequests;
    return RefreshIndicator(
      color: AppColors.brandRed,
      onRefresh: _loadApprovals,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          if (pending == null && _approvalsError != null)
            EmptyState.error(_approvalsError!, onRetry: _loadApprovals)
          else if (pending == null)
            const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: AppColors.brandRed)))
          else ...[
            SectionLabel('NEW REGISTRATIONS (${pending.length})'),
            if (pending.isEmpty)
              const EmptyState(icon: Icons.how_to_reg_outlined, title: 'Nobody waiting', message: 'People who sign up to your estate appear here for approval.')
            else
              for (final member in pending)
                _memberTile(
                  member,
                  trailing: _deciding.contains(member.id)
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.brandRed))
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Reject',
                              icon: const Icon(Icons.close_rounded, color: AppColors.error),
                              onPressed: () => _review(member, 'rejected'),
                            ),
                            IconButton(
                              tooltip: 'Approve',
                              icon: const Icon(Icons.check_circle_rounded, color: AppColors.success),
                              onPressed: () => _review(member, 'active'),
                            ),
                          ],
                        ),
                ),
            const SizedBox(height: 20),
            SectionLabel('HOUSE MOVES (${changes?.length ?? 0})'),
            if (changes == null || changes.isEmpty)
              const EmptyState(icon: Icons.move_down_rounded, title: 'No move requests', message: 'Residents asking to change house appear here.')
            else
              for (final request in changes)
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(request.fullName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        const SizedBox(height: 4),
                        Text(
                          '${request.from ?? 'No house'}  →  ${request.to ?? '?'}',
                          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 10),
                        if (_deciding.contains(-request.membershipId))
                          const LinearProgressIndicator(color: AppColors.brandRed)
                        else
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => _decideChange(request, false),
                                  child: const Text('Refuse', style: TextStyle(color: AppColors.error)),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ElevatedButton(onPressed: () => _decideChange(request, true), child: const Text('Approve Move')),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
          ],
        ],
      ),
    );
  }

  Widget _buildLogsTab() {
    final (action, result) = _logFilters[_logFilter]!;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
          child: _searchField('Search visitor, code, issuer or officer', (v) => _debounced(() => _logSearch = v.trim())),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: FilterChips(labels: _logFilters.keys.toList(), selected: _logFilter, onSelected: (f) => setState(() => _logFilter = f)),
        ),
        Expanded(
          child: PagedList<GateLogEntry>(
            reloadKey: '$_logFilter|$_logSearch|$_version',
            load: (page) => EstateApi.instance.logs(
              action: action,
              result: result,
              search: _logSearch.isEmpty ? null : _logSearch,
              page: page,
            ),
            empty: const EmptyState(icon: Icons.receipt_long_outlined, title: 'No gate activity', message: 'Every entry, exit and refusal at the gate appears here.'),
            itemBuilder: (context, log) => GateLogTile(log: log),
          ),
        ),
      ],
    );
  }

  Widget _buildSecurityTab() {
    return PagedList<EstateMember>(
      reloadKey: _version,
      load: (page) => EstateApi.instance.members(role: 'estate_security', page: page),
      header: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: OutlinedButton.icon(
          onPressed: () => _createUser(security: true),
          icon: const Icon(Icons.add_moderator_rounded, color: AppColors.brandRed),
          label: const Text('Add a portal officer', style: TextStyle(color: AppColors.textPrimary)),
        ),
      ),
      empty: const EmptyState(icon: Icons.shield_outlined, title: 'No portal officers', message: 'Officers who sign up to your estate, or that you add, appear here.'),
      itemBuilder: (context, member) => _memberTile(member),
    );
  }

  Widget _buildSettingsTab() {
    return ProfileTab(
      extra: [
        ProfileLinkCard(
          icon: Icons.add_road_rounded,
          title: 'Streets & Houses',
          subtitle: 'What residents choose from when they sign up',
          onTap: () => _open(const StreetsHousesScreen()),
        ),
        ProfileLinkCard(
          icon: Icons.campaign_rounded,
          title: 'Estate Notices',
          subtitle: 'Post announcements to everyone in the estate',
          onTap: () => _open(const EstateNoticesScreen(canManage: true)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['Estate Admin', 'Residents', 'Approvals', 'Gate Logs', 'Portal Team', 'Settings'];
    final waiting = (_pending?.length ?? 0) + (_changeRequests?.length ?? 0);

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
            _buildOverviewTab(),
            _buildResidentsTab(),
            _buildApprovalsTab(),
            _buildLogsTab(),
            _buildSecurityTab(),
            _buildSettingsTab(),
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
          const PasspointNavItem(icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard_rounded, label: 'Overview'),
          const PasspointNavItem(icon: Icons.people_outline_rounded, activeIcon: Icons.people_rounded, label: 'Residents'),
          PasspointNavItem(
            icon: Icons.how_to_reg_outlined,
            activeIcon: Icons.how_to_reg_rounded,
            label: 'Approvals',
            badgeCount: waiting > 0 ? waiting : null,
          ),
          const PasspointNavItem(icon: Icons.receipt_long_outlined, activeIcon: Icons.receipt_long_rounded, label: 'Gate Logs'),
          const PasspointNavItem(icon: Icons.shield_outlined, activeIcon: Icons.shield_rounded, label: 'Portal'),
          const PasspointNavItem(icon: Icons.settings_outlined, activeIcon: Icons.settings_rounded, label: 'Settings'),
        ],
      ),
    );
  }
}
