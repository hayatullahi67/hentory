import 'dart:async';

import 'package:flutter/material.dart';
import '../../../core/services/account_service.dart';
import '../../../core/models/account_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/code_scanner_screen.dart';
import '../../../core/widgets/picker_sheet.dart';
import '../../../core/widgets/stats_charts.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/auth_flow.dart';
import '../../auth/forgot_password_screen.dart';
import '../../notifications/notification_bell_button.dart';
import '../../profile/widgets/profile_tab.dart';
import '../data/event_api.dart';
import '../data/event_models.dart';
import '../widgets/event_ui.dart';
import '../widgets/invitation_form_sheet.dart';
import 'event_detail_screen.dart';
import 'event_form_screen.dart';

/// The event organiser's console: the next event at a glance, every event,
/// the door security team (approvals, which event and door each works),
/// and settings.
class EventOrganizerDashboardScreen extends StatefulWidget {
  const EventOrganizerDashboardScreen({super.key});

  @override
  State<EventOrganizerDashboardScreen> createState() => _EventOrganizerDashboardScreenState();
}

class _EventOrganizerDashboardScreenState extends State<EventOrganizerDashboardScreen> {
  static const _eventFilters = {'Active': 'active', 'Completed': 'completed', 'Cancelled': 'cancelled', 'All': null};

  int _currentIndex = 0;
  int _version = 0;
  EventDashboard? _dashboard;
  Object? _dashboardError;
  String _eventFilter = 'Active';
  String _eventSearch = '';
  Timer? _debounce;
  final Set<int> _deciding = {};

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
      final dashboard = await EventApi.instance.dashboard();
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

  Future<void> _openEvent(int id) async {
    final changed = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => EventDetailScreen(eventId: id)));
    if (changed == true) _changed();
  }

  Future<void> _newEvent() async {
    final created = await Navigator.push<PlannedEvent>(context, MaterialPageRoute(builder: (_) => const EventFormScreen()));
    if (created != null) {
      _changed();
      await _openEvent(created.id);
    }
  }

  Future<void> _scanFor(PlannedEvent event) async {
    final code = await scanCode(context, title: 'Scan Invitation');
    if (code == null || !mounted) return;
    if (await runDoorCheck(context, code, eventId: event.id)) _changed();
  }

  Future<void> _inviteTo(PlannedEvent event) async {
    await showInvitationFormSheet(
      context,
      eventId: event.id,
      onCreated: (invitation) async {
        _changed();
        await showInvitationSheet(context, invitation, manage: true);
      },
    );
  }


  // --- Overview ----------------------------------------------------------------

  Widget _buildOverviewTab() {
    final dashboard = _dashboard;
    final focus = dashboard?.event;
    final organiser = AccountService.instance.activeMembership?.organization.name ?? 'Your events';
    String n(int Function(EventDashboard) of) => dashboard == null ? '–' : '${of(dashboard)}';
    return RefreshIndicator(
      color: AppColors.brandRed,
      onRefresh: _loadDashboard,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Text(organiser, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const Text('Event organiser', style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
          const SizedBox(height: 16),
          if ((dashboard?.pendingApprovals ?? 0) > 0) ...[
            Material(
              color: AppColors.pending.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              child: ListTile(
                onTap: () => setState(() => _currentIndex = 2),
                leading: const Icon(Icons.how_to_reg_rounded, color: AppColors.pending),
                title: Text('${dashboard!.pendingApprovals} officer(s) waiting for approval',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.pending)),
                trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.pending),
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (dashboard == null && _dashboardError != null)
            EmptyState.error(_dashboardError!, onRetry: _loadDashboard)
          else ...[
            Row(
              children: [
                Expanded(child: StatsCard(label: 'Upcoming', value: n((d) => d.upcomingEvents), subtext: 'Events ahead', onTap: () => setState(() => _currentIndex = 1))),
                const SizedBox(width: 10),
                Expanded(child: StatsCard(label: 'All Events', value: n((d) => d.totalEvents), subtext: dashboard == null ? null : '${dashboard.activeEvents} active')),
                const SizedBox(width: 10),
                Expanded(child: StatsCard(label: 'Portal', value: n((d) => d.securityTeam), subtext: 'Door team', onTap: () => setState(() => _currentIndex = 2))),
              ],
            ),
            const SizedBox(height: 22),
            SectionLabel(focus == null ? 'YOUR NEXT EVENT' : (focus.startsAt.isAfter(DateTime.now()) ? 'YOUR NEXT EVENT' : 'LATEST EVENT')),
            if (focus == null)
              EmptyState(
                icon: Icons.event_available_rounded,
                title: 'No events yet',
                message: 'Create your first event, then invite guests and add your door team.',
                actionLabel: 'Create Event',
                onAction: _newEvent,
              )
            else ...[
              EventCard(event: focus, onTap: () => _openEvent(focus.id)),
              if (focus.securityAssigned != null)
                Text('${focus.securityAssigned} portal officer(s) on this event',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              if (focus.isActive) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _inviteTo(focus),
                        icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                        label: const Text('Invite Guest'),
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.brandRed, foregroundColor: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _scanFor(focus),
                        icon: const Icon(Icons.qr_code_scanner_rounded, color: AppColors.brandRed),
                        label: const Text('Door Check-in', style: TextStyle(color: AppColors.textPrimary)),
                      ),
                    ),
                  ],
                ),
              ],
            ],
            const SizedBox(height: 16),
            AppButton(text: 'Create a New Event', icon: Icons.add_rounded, isSecondary: true, onPressed: _newEvent),
            if (focus != null) ...[
              const SizedBox(height: 20),
              DatedActivityChartCard<DoorLogEntry>(
                title: 'Door Check-in Statistics',
                reloadKey: '$_version|${focus.id}',
                load: (page) => EventApi.instance.doorLogs(focus.id, page: page),
                timeOf: (log) => log.time,
                buildBars: (items) => [
                  BarDatum(label: 'Checked In', value: items.where((l) => !l.isDenied && !l.isUndo).length, color: AppColors.success),
                  BarDatum(label: 'Refused', value: items.where((l) => l.isDenied).length, color: AppColors.error),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }

  // --- Events ------------------------------------------------------------------

  Widget _buildEventsTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
          child: TextField(
            decoration: const InputDecoration(hintText: 'Search events by name or venue', prefixIcon: Icon(Icons.search_rounded)),
            onChanged: (v) {
              _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 400), () {
                if (mounted) setState(() => _eventSearch = v.trim());
              });
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: FilterChips(labels: _eventFilters.keys.toList(), selected: _eventFilter, onSelected: (f) => setState(() => _eventFilter = f)),
        ),
        Expanded(
          child: PagedList<PlannedEvent>(
            reloadKey: '$_eventFilter|$_eventSearch|$_version',
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 90),
            load: (page) => EventApi.instance.events(
              status: _eventFilters[_eventFilter],
              search: _eventSearch.isEmpty ? null : _eventSearch,
              page: page,
            ),
            empty: EmptyState(icon: Icons.event_note_rounded, title: 'No events here', actionLabel: 'Create Event', onAction: _newEvent),
            itemBuilder: (context, event) => EventCard(event: event, onTap: () => _openEvent(event.id)),
          ),
        ),
      ],
    );
  }

  // --- Team --------------------------------------------------------------------

  Future<void> _review(EventOfficer officer, String status) async {
    if (status != 'active' &&
        !await confirmAction(
          context,
          title: status == 'rejected' ? 'Reject ${officer.fullName}?' : 'Suspend ${officer.fullName}?',
          message: status == 'rejected' ? 'They are told and cannot work your events.' : 'They cannot use the door until you activate them.',
          confirmLabel: status == 'rejected' ? 'Reject' : 'Suspend',
        )) {
      return;
    }
    setState(() => _deciding.add(officer.id));
    try {
      await EventApi.instance.reviewOfficer(officer.id, status);
      if (!mounted) return;
      showSuccessSnack(context, status == 'active' ? '${officer.fullName} can now work the door.' : 'Done.');
      _changed();
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _deciding.remove(officer.id));
    }
  }

  Future<void> _officerActions(EventOfficer officer) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: CircleAvatar(child: Text(officer.initials)),
              title: Text(officer.fullName, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text([officer.email, ?officer.phone].join(' • ')),
            ),
            const Divider(color: AppColors.border),
            ListTile(leading: const Icon(Icons.event_rounded), title: const Text('Move to another event'), onTap: () => Navigator.pop(context, 'event')),
            ListTile(leading: const Icon(Icons.door_front_door_outlined), title: const Text('Set their door'), onTap: () => Navigator.pop(context, 'gate')),
            if (officer.status == 'active')
              ListTile(
                leading: const Icon(Icons.pause_circle_outline_rounded, color: AppColors.error),
                title: const Text('Suspend', style: TextStyle(color: AppColors.error)),
                onTap: () => Navigator.pop(context, 'suspend'),
              )
            else
              ListTile(leading: const Icon(Icons.check_circle_outline_rounded, color: AppColors.success), title: const Text('Activate'), onTap: () => Navigator.pop(context, 'activate')),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;
    try {
      switch (action) {
        case 'event':
          final event = await pickActiveEvent(context, 'Which event should ${officer.fullName} work?');
          if (event == null) return;
          await EventApi.instance.postOfficer(officer.id, eventId: event.id);
          if (mounted) showSuccessSnack(context, '${officer.fullName} now works ${event.label}. They are notified.');
          _changed();
        case 'gate':
          final controller = TextEditingController(text: officer.assignedGate ?? '');
          final gate = await showDialog<String>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Which door?'),
              content: TextField(controller: controller, decoration: const InputDecoration(hintText: 'e.g. Main Entrance')),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                ElevatedButton(onPressed: () => Navigator.pop(context, controller.text), child: const Text('Save')),
              ],
            ),
          );
          if (gate == null) return;
          await EventApi.instance.postOfficer(officer.id, gate: gate);
          if (mounted) showSuccessSnack(context, 'Door updated.');
          _changed();
        case 'suspend':
          await _review(officer, 'suspended');
        case 'activate':
          await _review(officer, 'active');
      }
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    }
  }

  Future<void> _addOfficer() async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => const _AddOfficerSheet(),
    );
    if (created == true) _changed();
  }

  Widget _officerTile(EventOfficer officer, {Widget? trailing}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: officer.status == 'pending' ? null : () => _officerActions(officer),
        leading: CircleAvatar(
          backgroundColor: AppColors.brandRed.withValues(alpha: 0.13),
          child: Text(officer.initials, style: const TextStyle(color: AppColors.brandRed, fontWeight: FontWeight.bold)),
        ),
        title: Text(officer.fullName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(
          [officer.eventTitle ?? 'No event', officer.assignedGate ?? 'No door set', '${officer.checkIns} check-ins'].join(' • '),
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        trailing: trailing ??
            Pill(officer.status[0].toUpperCase() + officer.status.substring(1),
                officer.status == 'active' ? AppColors.success : (officer.status == 'pending' ? AppColors.pending : AppColors.error)),
      ),
    );
  }

  Widget _buildTeamTab() {
    return PagedList<EventOfficer>(
      reloadKey: _version,
      load: (page) => EventApi.instance.officers(page: page),
      header: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: AppButton(text: 'Add a Door Officer', icon: Icons.add_moderator_rounded, onPressed: _addOfficer),
      ),
      empty: const EmptyState(
        icon: Icons.shield_outlined,
        title: 'No door team yet',
        message: 'Officers who sign up for your events, or that you add, appear here.',
      ),
      itemBuilder: (context, officer) => _officerTile(
        officer,
        trailing: officer.status != 'pending'
            ? null
            : _deciding.contains(officer.id)
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.brandRed))
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(icon: const Icon(Icons.close_rounded, color: AppColors.error), onPressed: () => _review(officer, 'rejected')),
                      IconButton(icon: const Icon(Icons.check_circle_rounded, color: AppColors.success), onPressed: () => _review(officer, 'active')),
                    ],
                  ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['Organiser', 'My Events', 'Door Team', 'Settings'];
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_currentIndex]),
        centerTitle: true,
        actions: [
          const NotificationBellButton(),
          const AccountSwitchAppBarButton(),
          IconButton(tooltip: 'Sign out', icon: const Icon(Icons.logout_rounded, color: AppColors.error), onPressed: () => signOut(context)),
        ],
      ),
      floatingActionButton: _currentIndex == 1
          ? FloatingActionButton.extended(
              onPressed: _newEvent,
              backgroundColor: AppColors.brandRed,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('New Event'),
            )
          : null,
      body: SafeArea(
        child: IndexedStack(
          index: _currentIndex,
          children: [_buildOverviewTab(), _buildEventsTab(), _buildTeamTab(), const ProfileTab()],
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
          const PasspointNavItem(icon: Icons.event_note_outlined, activeIcon: Icons.event_note_rounded, label: 'Events'),
          PasspointNavItem(
            icon: Icons.shield_outlined,
            activeIcon: Icons.shield_rounded,
            label: 'Team',
            badgeCount: (_dashboard?.pendingApprovals ?? 0) > 0 ? _dashboard!.pendingApprovals : null,
          ),
          const PasspointNavItem(icon: Icons.settings_outlined, activeIcon: Icons.settings_rounded, label: 'Settings'),
        ],
      ),
    );
  }
}

/// Lets the organiser search and pick one of their active events.
Future<PickItem?> pickActiveEvent(BuildContext context, String title) => showPickerSheet(
      context,
      title: title,
      searchable: true,
      load: (search) async {
        final page = await EventApi.instance.events(status: 'active', search: search.isEmpty ? null : search);
        return [for (final e in page.items) PickItem(id: e.id, label: e.title, subtitle: '${formatEventDate(e.startsAt)} • ${e.venue}')];
      },
      emptyMessage: 'No active events. Create an event first.',
    );

/// The organiser adds a door officer for one of their events, with a
/// starting password. They choose their own at first sign-in.
class _AddOfficerSheet extends StatefulWidget {
  const _AddOfficerSheet();

  @override
  State<_AddOfficerSheet> createState() => _AddOfficerSheetState();
}

class _AddOfficerSheetState extends State<_AddOfficerSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _gateController = TextEditingController();
  PickItem? _event;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_nameController, _emailController, _phoneController, _passwordController, _gateController]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final event = _event;
    if (event == null) {
      showErrorSnack(context, 'Choose the event they will work.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final phone = _phoneController.text.trim();
    try {
      await EventApi.instance.createOfficer({
        'fullName': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        if (phone.isNotEmpty) 'phone': phone,
        'password': _passwordController.text,
        'eventId': event.id,
        if (_gateController.text.trim().isNotEmpty) 'assignedGate': _gateController.text.trim(),
      });
      if (!mounted) return;
      showSuccessSnack(context, '${_nameController.text.trim()} can now sign in. Give them the starting password.');
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Add a Door Officer', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text('They are active at once and choose their own password at first sign-in.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
              const SizedBox(height: 16),
              AppTextField(
                labelText: 'Full Name',
                controller: _nameController,
                prefixIcon: Icons.person_outline_rounded,
                validator: (v) => (v ?? '').trim().length < 2 ? 'Enter their full name' : null,
              ),
              const SizedBox(height: 12),
              AppTextField(
                labelText: 'Email Address',
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                prefixIcon: Icons.alternate_email_rounded,
                validator: (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((v ?? '').trim()) ? null : 'Enter a valid email',
              ),
              const SizedBox(height: 12),
              AppTextField(labelText: 'Phone (optional)', controller: _phoneController, keyboardType: TextInputType.phone, prefixIcon: Icons.phone_android_rounded),
              const SizedBox(height: 12),
              AppTextField(
                labelText: 'Starting Password',
                hintText: 'At least 8 characters',
                controller: _passwordController,
                isPassword: true,
                prefixIcon: Icons.key_rounded,
                validator: validateNewPassword,
              ),
              const SizedBox(height: 12),
              Material(
                color: AppColors.surfaceElevated,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.border)),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  onTap: () async {
                    final picked = await pickActiveEvent(context, 'Which event will they work?');
                    if (picked != null) setState(() => _event = picked);
                  },
                  leading: const Icon(Icons.event_rounded, size: 20, color: AppColors.textSecondary),
                  title: Text(_event?.label ?? 'Event they work', style: const TextStyle(fontSize: 14)),
                  subtitle: Text(_event?.subtitle ?? 'Tap to choose one of your active events', style: const TextStyle(fontSize: 12)),
                  trailing: const Icon(Icons.arrow_drop_down_rounded),
                ),
              ),
              const SizedBox(height: 12),
              AppTextField(labelText: 'Door (optional)', hintText: 'e.g. Main Entrance', controller: _gateController, prefixIcon: Icons.door_front_door_outlined),
              const SizedBox(height: 20),
              AppButton(text: 'Add Officer', isLoading: _saving, onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}
