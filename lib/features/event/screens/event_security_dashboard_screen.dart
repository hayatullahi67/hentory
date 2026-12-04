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
import '../data/event_api.dart';
import '../data/event_models.dart';
import '../widgets/event_ui.dart';

/// The door officer's terminal for the one event they are assigned to:
/// scan or type invitation codes, search the guest list, and the door log.
class EventSecurityDashboardScreen extends StatefulWidget {
  const EventSecurityDashboardScreen({super.key});

  @override
  State<EventSecurityDashboardScreen> createState() => _EventSecurityDashboardScreenState();
}

class _EventSecurityDashboardScreenState extends State<EventSecurityDashboardScreen> {
  static const _logFilters = {'All': null, 'Checked In': 'success', 'Refused': 'denied'};

  int _currentIndex = 0;
  int _version = 0;
  EventDashboard? _dashboard;
  Object? _error;
  String _search = '';
  String _logFilter = 'All';
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final dashboard = await EventApi.instance.dashboard();
      if (mounted) {
        setState(() {
          _dashboard = dashboard;
          _error = null;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  void _changed() {
    setState(() => _version++);
    _load();
  }

  Future<void> _check(String? code) async {
    if (code == null || code.trim().isEmpty || !mounted) return;
    if (await runDoorCheck(context, code)) _changed();
  }

  Future<void> _typeCode() async {
    final controller = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enter Invitation Code'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(hintText: 'e.g. 2155372'),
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

  Widget _noEvent() => const Padding(
        padding: EdgeInsets.all(20),
        child: EmptyState(
          icon: Icons.event_busy_rounded,
          title: 'No event assigned',
          message: 'The organiser has not assigned you to an event yet. You will be notified when they do.',
        ),
      );

  Widget _buildDoorTab(PlannedEvent? event) {
    final dashboard = _dashboard;
    return RefreshIndicator(
      color: AppColors.brandRed,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
            child: Row(
              children: [
                const Icon(Icons.badge_rounded, color: AppColors.brandRed, size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(AccountService.instance.user?.fullName ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text(
                        [dashboard?.assignedGate ?? 'Door not set', if (dashboard != null) '${dashboard.myCheckIns} checked in by you'].join(' • '),
                        style: const TextStyle(fontSize: 12, color: AppColors.success, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (dashboard == null && _error != null)
            EmptyState.error(_error!, onRetry: _load)
          else if (dashboard == null)
            const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator(color: AppColors.brandRed)))
          else if (event == null)
            _noEvent()
          else ...[
            EventCard(event: event),
            const SizedBox(height: 8),
            if (!event.isActive)
              Text('This event is ${event.status}: the door is closed.', style: const TextStyle(color: AppColors.error), textAlign: TextAlign.center)
            else ...[
              SizedBox(
                height: 140,
                child: ElevatedButton(
                  onPressed: () async => _check(await scanCode(context, title: 'Scan Invitation')),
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
                      Text('Scan Invitation', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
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
            ],
            const SizedBox(height: 20),
            DatedActivityChartCard<DoorLogEntry>(
              title: 'Door Check-in Statistics',
              reloadKey: '$_version|${event.id}',
              load: (page) => EventApi.instance.doorLogs(event.id, page: page),
              timeOf: (log) => log.time,
              buildBars: (items) => [
                BarDatum(label: 'Checked In', value: items.where((l) => !l.isDenied && !l.isUndo).length, color: AppColors.success),
                BarDatum(label: 'Refused', value: items.where((l) => l.isDenied).length, color: AppColors.error),
              ],
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['Event Door', 'Guest List', 'Door Log', 'My Profile'];
    final event = _dashboard?.event;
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
            _buildDoorTab(event),
            event == null
                ? _noEvent()
                : Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                        child: TextField(
                          decoration: const InputDecoration(hintText: 'Search guest, phone, table or code', prefixIcon: Icon(Icons.search_rounded)),
                          onChanged: (v) {
                            _debounce?.cancel();
                            _debounce = Timer(const Duration(milliseconds: 400), () {
                              if (mounted) setState(() => _search = v.trim());
                            });
                          },
                        ),
                      ),
                      Expanded(
                        child: PagedList<Invitation>(
                          reloadKey: '$_search|$_version|${event.id}',
                          load: (page) => EventApi.instance.invitations(event.id, search: _search.isEmpty ? null : _search, page: page),
                          empty: const EmptyState(icon: Icons.mail_outline_rounded, title: 'No guests found'),
                          itemBuilder: (context, invitation) => InvitationTile(
                            invitation: invitation,
                            onTap: () => showInvitationSheet(context, invitation),
                          ),
                        ),
                      ),
                    ],
                  ),
            event == null
                ? _noEvent()
                : PeriodLogView<DoorLogEntry>(
                    reloadKey: '$_logFilter|$_version|${event.id}',
                    load: (page) => EventApi.instance.doorLogs(event.id, result: _logFilters[_logFilter], page: page),
                    timeOf: (log) => log.time,
                    filterRow: FilterChips(
                      labels: _logFilters.keys.toList(),
                      selected: _logFilter,
                      onSelected: (f) => setState(() => _logFilter = f),
                    ),
                    buildStats: (items) => [
                      PeriodStat('In', items.where((l) => !l.isDenied && !l.isUndo).length, AppColors.success),
                      PeriodStat('Refused', items.where((l) => l.isDenied).length, AppColors.error),
                    ],
                    emptyTitle: 'Nobody at the door',
                    itemBuilder: (context, log) => DoorLogTile(log: log),
                  ),
            const ProfileTab(),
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
          PasspointNavItem(icon: Icons.qr_code_scanner_outlined, activeIcon: Icons.qr_code_scanner_rounded, label: 'Door'),
          PasspointNavItem(icon: Icons.groups_outlined, activeIcon: Icons.groups_rounded, label: 'Guests'),
          PasspointNavItem(icon: Icons.receipt_long_outlined, activeIcon: Icons.receipt_long_rounded, label: 'Log'),
          PasspointNavItem(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: 'Profile'),
        ],
      ),
    );
  }
}
