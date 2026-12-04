import 'dart:async';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/constants/enums.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/list_ui.dart';
import '../../../core/widgets/stats_charts.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/auth_flow.dart';
import '../../estate/data/estate_models.dart' show formatMoment;
import '../../notifications/notification_bell_button.dart';
import '../../profile/widgets/profile_tab.dart';
import '../data/admin_api.dart';
import '../data/admin_models.dart';
import 'organization_detail_screen.dart';
import 'user_detail_sheet.dart';

/// The platform console: totals across every estate, school and event,
/// activating new organisations, managing users, the audit and gate logs,
/// and the platform-wide rules.
class SuperAdminDashboardScreen extends StatefulWidget {
  const SuperAdminDashboardScreen({super.key});

  @override
  State<SuperAdminDashboardScreen> createState() => _SuperAdminDashboardScreenState();
}

class _SuperAdminDashboardScreenState extends State<SuperAdminDashboardScreen> {
  static const _typeFilters = {'All': null, 'Estates': 'estate', 'Schools': 'school', 'Events': 'event'};
  static const _statusFilters = {'All': null, 'Pending': 'pending', 'Active': 'active', 'Suspended': 'suspended', 'Rejected': 'rejected'};
  static const _userFilters = {'All': null, 'Active': 'active', 'Suspended': 'suspended'};
  static const _auditFilters = {
    'All': null,
    'Sign-ins': 'login.',
    'Sign-ups': 'register.',
    'Organisations': 'organization.',
    'Users': 'user.',
    'Sessions': 'session.',
  };

  int _currentIndex = 0;
  int _version = 0;

  PlatformDashboard? _dashboard;
  Object? _dashboardError;
  final Set<int> _activating = {};

  String _typeFilter = 'All';
  String _statusFilter = 'All';
  String _orgSearch = '';
  String _userFilter = 'All';
  String _userSearch = '';
  bool _showGateLogs = false;
  String _auditFilter = 'All';
  String _auditSearch = '';
  bool _exporting = false;
  Timer? _debounce;

  List<PlatformSetting>? _settings;
  Map<String, int> _draft = {};
  Object? _settingsError;
  bool _savingSettings = false;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
    _loadSettings();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _loadDashboard() async {
    try {
      final dashboard = await AdminApi.instance.dashboard();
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

  Future<void> _loadSettings() async {
    try {
      final settings = await AdminApi.instance.settings();
      if (mounted) {
        setState(() {
          _settings = settings;
          _draft = {for (final s in settings) s.key: s.value};
          _settingsError = null;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _settingsError = error);
    }
  }

  void _changed() {
    setState(() => _version++);
    _loadDashboard();
  }

  void _debounced(void Function() apply) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) setState(apply);
    });
  }

  Future<void> _openOrganization(int id) async {
    final changed = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => OrganizationDetailScreen(organizationId: id)));
    if (changed == true) _changed();
  }

  Future<void> _openUser(int id) async {
    if (await showUserDetailSheet(context, id)) _changed();
  }

  Future<void> _quickActivate(AwaitingOrganization organization) async {
    final sure = await confirmAction(
      context,
      title: 'Activate ${organization.name}?',
      message: '${organization.adminName} will be told and can sign in and start using Hentory.',
      confirmLabel: 'Activate',
      destructive: false,
    );
    if (!sure) return;
    setState(() => _activating.add(organization.id));
    try {
      await AdminApi.instance.setOrganizationStatus(organization.id, 'active');
      if (!mounted) return;
      showSuccessSnack(context, '${organization.name} is now active.');
      _changed();
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _activating.remove(organization.id));
    }
  }

  Future<void> _exportAudit() async {
    setState(() => _exporting = true);
    try {
      final bytes = await AdminApi.instance.exportAuditLogs(
        action: _auditFilters[_auditFilter],
        search: _auditSearch.isEmpty ? null : _auditSearch,
      );
      final date = DateTime.now().toIso8601String().substring(0, 10);
      await SharePlus.instance.share(ShareParams(
        files: [XFile.fromData(bytes, mimeType: 'text/csv', name: 'passpoint-audit-$date.csv')],
        fileNameOverrides: ['passpoint-audit-$date.csv'],
        subject: 'Hentory audit log $date',
      ));
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _saveSettings() async {
    final settings = _settings!;
    final changes = {
      for (final setting in settings)
        if (_draft[setting.key] != setting.value) setting.key: _draft[setting.key]!,
    };
    if (changes.isEmpty) return;
    setState(() => _savingSettings = true);
    try {
      final updated = await AdminApi.instance.updateSettings(changes);
      if (!mounted) return;
      setState(() {
        _settings = updated;
        _draft = {for (final s in updated) s.key: s.value};
      });
      showSuccessSnack(context, 'Platform rules saved. New codes follow them straight away.');
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _savingSettings = false);
    }
  }

  Widget _searchField(String hint, ValueChanged<String> onChanged) => TextField(
        style: const TextStyle(color: AppColors.textPrimary),
        decoration: InputDecoration(hintText: hint, prefixIcon: const Icon(Icons.search_rounded)),
        onChanged: onChanged,
      );

  // --- TAB 0: PULSE ----------------------------------------------------------

  Widget _buildPulseTab() {
    final dashboard = _dashboard;
    String n(int Function(PlatformDashboard) of) => dashboard == null ? '–' : '${of(dashboard)}';
    TypeCounts? counts(OrganizationType type) => dashboard?.byType[type];

    return RefreshIndicator(
      color: AppColors.brandRed,
      onRefresh: _loadDashboard,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          const Text('Platform Pulse', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
          const SizedBox(height: 2),
          const Text('Every estate, school and event on Hentory', style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
          const SizedBox(height: 16),
          if (dashboard == null && _dashboardError != null)
            EmptyState.error(_dashboardError!, onRetry: _loadDashboard)
          else ...[
            Row(
              children: [
                Expanded(
                  child: StatsCard(
                    label: 'Users',
                    value: n((d) => d.usersTotal),
                    subtext: dashboard == null ? null : '${dashboard.usersSuspended} suspended',
                    onTap: () => setState(() => _currentIndex = 2),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatsCard(
                    label: 'Organisations',
                    value: n((d) => d.organizationsTotal),
                    subtext: dashboard == null ? null : '${dashboard.organizationsPending} awaiting activation',
                    onTap: () => setState(() => _currentIndex = 1),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                for (final type in OrganizationType.values) ...[
                  if (type != OrganizationType.values.first) const SizedBox(width: 10),
                  Expanded(
                    child: StatsCard(
                      label: '${type.title}s',
                      value: counts(type) == null ? '–' : '${counts(type)!.active}',
                      subtext: counts(type) == null ? null : '${counts(type)!.pending} pending',
                      onTap: () => setState(() {
                        _typeFilter = _typeFilters.entries.firstWhere((e) => e.value == type.name).key;
                        _statusFilter = 'All';
                        _currentIndex = 1;
                      }),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: StatsCard(label: 'Gate Entries', value: n((d) => d.gateEntriesToday), subtext: 'Today, all estates')),
                const SizedBox(width: 10),
                Expanded(child: StatsCard(label: 'Sign-ins', value: n((d) => d.signInsToday), subtext: 'Today')),
              ],
            ),
            if (dashboard != null) ...[
              const SizedBox(height: 18),
              StatsBarChartCard(
                title: 'Organisations by Type',
                subtitle: '${dashboard.organizationsTotal} total • ${dashboard.organizationsPending} pending',
                bars: [
                  BarDatum(label: 'Estates', value: counts(OrganizationType.estate)?.total ?? 0, color: AppColors.brandRed),
                  BarDatum(label: 'Schools', value: counts(OrganizationType.school)?.total ?? 0, color: AppColors.success),
                  BarDatum(label: 'Events', value: counts(OrganizationType.event)?.total ?? 0, color: AppColors.pending),
                ],
              ),
              const SizedBox(height: 14),
              DatedActivityChartCard<PlatformGateEntry>(
                title: 'Platform Gate Statistics',
                reloadKey: _version,
                load: (page) => AdminApi.instance.gateLogs(page: page),
                timeOf: (entry) => entry.time,
                buildBars: (items) => [
                  BarDatum(label: 'Entries', value: items.where((e) => !e.isDenied && e.action == 'entry').length, color: AppColors.success),
                  BarDatum(label: 'Exits', value: items.where((e) => !e.isDenied && e.action == 'exit').length, color: AppColors.pending),
                  BarDatum(label: 'Refused', value: items.where((e) => e.isDenied).length, color: AppColors.error),
                ],
              ),
            ],
          ],
          const SizedBox(height: 24),
          SectionLabel(
            'AWAITING ACTIVATION',
            trailing: TextButton(
              onPressed: () => setState(() {
                _statusFilter = 'Pending';
                _typeFilter = 'All';
                _currentIndex = 1;
              }),
              child: const Text('See all', style: TextStyle(fontSize: 12, color: AppColors.brandRed, fontWeight: FontWeight.bold)),
            ),
          ),
          if (dashboard != null && dashboard.awaitingActivation.isEmpty)
            const EmptyState(icon: Icons.verified_outlined, title: 'Nothing waiting', message: 'New estates, schools and organisers appear here for activation.')
          else if (dashboard != null)
            for (final organization in dashboard.awaitingActivation)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  onTap: () => _openOrganization(organization.id),
                  leading: Icon(organization.type.icon, color: AppColors.brandRed),
                  title: Text(organization.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  subtitle: Text(
                    '${organization.adminName} • ${formatMoment(organization.createdAt)}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  trailing: _activating.contains(organization.id)
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.brandRed))
                      : TextButton(
                          onPressed: () => _quickActivate(organization),
                          child: const Text('Activate', style: TextStyle(color: AppColors.success, fontWeight: FontWeight.bold)),
                        ),
                ),
              ),
        ],
      ),
    );
  }

  // --- TAB 1: TENANTS --------------------------------------------------------

  Widget _buildTenantsTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
          child: _searchField('Search organisations by name', (v) => _debounced(() => _orgSearch = v.trim())),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: FilterChips(labels: _typeFilters.keys.toList(), selected: _typeFilter, onSelected: (f) => setState(() => _typeFilter = f)),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: FilterChips(labels: _statusFilters.keys.toList(), selected: _statusFilter, onSelected: (f) => setState(() => _statusFilter = f)),
        ),
        Expanded(
          child: PagedList<PlatformOrganization>(
            reloadKey: '$_typeFilter|$_statusFilter|$_orgSearch|$_version',
            load: (page) => AdminApi.instance.organizations(
              type: _typeFilters[_typeFilter],
              status: _statusFilters[_statusFilter],
              search: _orgSearch.isEmpty ? null : _orgSearch,
              page: page,
            ),
            empty: const EmptyState(icon: Icons.domain_disabled_outlined, title: 'No organisations here', message: 'Try another filter.'),
            itemBuilder: (context, organization) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                onTap: () => _openOrganization(organization.id),
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: AppColors.brandRed.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                  child: Icon(organization.type.icon, color: AppColors.brandRed, size: 22),
                ),
                title: Text(organization.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                subtitle: Text(
                  '${organization.admin.fullName} • ${organization.memberCount} member${organization.memberCount == 1 ? '' : 's'}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                trailing: StatusBadge.custom(text: capitalize(organization.status), color: statusColor(organization.status)),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // --- TAB 2: USERS ----------------------------------------------------------

  Widget _buildUsersTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
          child: _searchField('Search name, email or phone', (v) => _debounced(() => _userSearch = v.trim())),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: FilterChips(labels: _userFilters.keys.toList(), selected: _userFilter, onSelected: (f) => setState(() => _userFilter = f)),
        ),
        Expanded(
          child: PagedList<PlatformUser>(
            reloadKey: '$_userFilter|$_userSearch|$_version',
            load: (page) => AdminApi.instance.users(
              status: _userFilters[_userFilter],
              search: _userSearch.isEmpty ? null : _userSearch,
              page: page,
            ),
            empty: const EmptyState(icon: Icons.person_search_outlined, title: 'No users found'),
            itemBuilder: (context, user) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                onTap: () => _openUser(user.id),
                leading: CircleAvatar(
                  backgroundColor: AppColors.brandRed.withValues(alpha: 0.13),
                  child: Text(user.initials, style: const TextStyle(color: AppColors.brandRed, fontWeight: FontWeight.bold)),
                ),
                title: Text(user.fullName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                subtitle: Text(
                  user.isSuperAdmin
                      ? 'Super Admin • ${user.email}'
                      : '${user.email} • ${user.accounts.length} account${user.accounts.length == 1 ? '' : 's'}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                trailing: StatusBadge.custom(text: capitalize(user.status), color: statusColor(user.status)),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // --- TAB 3: LOGS -----------------------------------------------------------

  Widget _buildLogsTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
          child: SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Audit Log'), icon: Icon(Icons.policy_rounded)),
              ButtonSegment(value: true, label: Text('Gate Log'), icon: Icon(Icons.door_front_door_rounded)),
            ],
            selected: {_showGateLogs},
            onSelectionChanged: (value) => setState(() => _showGateLogs = value.first),
          ),
        ),
        if (!_showGateLogs) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
            child: Row(
              children: [
                Expanded(child: _searchField('Search action, person or IP', (v) => _debounced(() => _auditSearch = v.trim()))),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'Export as CSV',
                  onPressed: _exporting ? null : _exportAudit,
                  icon: _exporting
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.download_rounded),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: FilterChips(labels: _auditFilters.keys.toList(), selected: _auditFilter, onSelected: (f) => setState(() => _auditFilter = f)),
          ),
          Expanded(
            child: PagedList<AuditEntry>(
              reloadKey: '$_auditFilter|$_auditSearch|$_version',
              load: (page) => AdminApi.instance.auditLogs(
                action: _auditFilters[_auditFilter],
                search: _auditSearch.isEmpty ? null : _auditSearch,
                page: page,
              ),
              empty: const EmptyState(icon: Icons.policy_outlined, title: 'Nothing recorded'),
              itemBuilder: (context, entry) => _auditTile(entry),
            ),
          ),
        ] else
          Expanded(
            child: PagedList<PlatformGateEntry>(
              reloadKey: _version,
              load: (page) => AdminApi.instance.gateLogs(page: page),
              empty: const EmptyState(icon: Icons.door_front_door_outlined, title: 'No gate activity yet'),
              itemBuilder: (context, entry) => _gateTile(entry),
            ),
          ),
      ],
    );
  }

  Widget _auditTile(AuditEntry entry) {
    final color = entry.isWarning ? AppColors.error : AppColors.textSecondary;
    final details = entry.details.entries
        .where((e) => e.value is String || e.value is num || e.value is bool)
        .map((e) => '${e.key}: ${e.value}')
        .take(3)
        .join(' • ');
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: entry.isWarning ? AppColors.error.withValues(alpha: 0.35) : AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(entry.isWarning ? Icons.warning_amber_rounded : Icons.policy_outlined, size: 16, color: color),
              const SizedBox(width: 6),
              Expanded(child: Text(entry.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5))),
              Text(formatMoment(entry.time), style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            [entry.userName ?? 'Unknown person', ?entry.ip].join(' • '),
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          if (details.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(details, style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
            ),
        ],
      ),
    );
  }

  Widget _gateTile(PlatformGateEntry entry) {
    final color = entry.isDenied ? AppColors.error : AppColors.success;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(entry.isDenied ? Icons.block_rounded : Icons.login_rounded, color: color),
        title: Text(
          '${entry.isDenied ? 'Refused' : (entry.action == 'exit' ? 'Left' : 'Entered')}: ${entry.visitorName ?? entry.code}',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
        ),
        subtitle: Text(
          [
            entry.organizationName,
            'Officer ${entry.officerName}',
            if (entry.createdByName != null) 'Code by ${entry.createdByName}',
          ].join(' • '),
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        trailing: Text(formatMoment(entry.time), style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
      ),
    );
  }

  // --- TAB 4: SETTINGS -------------------------------------------------------

  Widget _buildSettingsTab() {
    final settings = _settings;
    final dirty = settings != null && settings.any((s) => _draft[s.key] != s.value);
    return ProfileTab(
      extra: [
        const SizedBox(height: 6),
        const SectionLabel('PLATFORM RULES'),
        if (settings == null && _settingsError != null)
          EmptyState.error(_settingsError!, onRetry: _loadSettings)
        else if (settings == null)
          const Center(child: CircularProgressIndicator(color: AppColors.brandRed))
        else ...[
          for (final setting in settings)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(setting.label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        const SizedBox(height: 2),
                        Text('${setting.help} (${setting.min}–${setting.max})', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _draft[setting.key]! > setting.min ? () => setState(() => _draft[setting.key] = _draft[setting.key]! - 1) : null,
                    icon: const Icon(Icons.remove_circle_outline_rounded),
                  ),
                  SizedBox(
                    width: 52,
                    child: Text(
                      '${_draft[setting.key]} d',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                  IconButton(
                    onPressed: _draft[setting.key]! < setting.max ? () => setState(() => _draft[setting.key] = _draft[setting.key]! + 1) : null,
                    icon: const Icon(Icons.add_circle_outline_rounded),
                  ),
                ],
              ),
            ),
          if (dirty) AppButton(text: 'Save Rules', isLoading: _savingSettings, onPressed: _saveSettings),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['Super Admin', 'Organisations', 'Users', 'Logs', 'Settings'];
    final pending = _dashboard?.organizationsPending ?? 0;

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
          children: [_buildPulseTab(), _buildTenantsTab(), _buildUsersTab(), _buildLogsTab(), _buildSettingsTab()],
        ),
      ),
      bottomNavigationBar: PasspointBottomNavBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          if (index != _currentIndex) _changed();
          setState(() => _currentIndex = index);
        },
        items: [
          const PasspointNavItem(icon: Icons.monitor_heart_outlined, activeIcon: Icons.monitor_heart_rounded, label: 'Pulse'),
          PasspointNavItem(
            icon: Icons.domain_outlined,
            activeIcon: Icons.domain_rounded,
            label: 'Tenants',
            badgeCount: pending > 0 ? pending : null,
          ),
          const PasspointNavItem(icon: Icons.people_outline_rounded, activeIcon: Icons.people_rounded, label: 'Users'),
          const PasspointNavItem(icon: Icons.policy_outlined, activeIcon: Icons.policy_rounded, label: 'Logs'),
          const PasspointNavItem(icon: Icons.settings_outlined, activeIcon: Icons.settings_rounded, label: 'Settings'),
        ],
      ),
    );
  }
}
