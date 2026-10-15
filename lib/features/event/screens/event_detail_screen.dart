import 'dart:async';

import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/code_scanner_screen.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/auth_flow.dart';
import '../data/event_api.dart';
import '../data/event_models.dart';
import '../widgets/event_ui.dart';
import '../widgets/invitation_form_sheet.dart';
import 'event_form_screen.dart';

/// One event for the organiser: live head counts, the guest list, the door
/// log, inviting guests, checking them in at the door, and editing,
/// cancelling or completing the event. Returns true when something changed.
class EventDetailScreen extends StatefulWidget {
  final int eventId;

  const EventDetailScreen({super.key, required this.eventId});

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  static const _statusFilters = {'All': null, 'Invited': 'invited', 'Arrived': 'checked_in', 'Cancelled': 'cancelled'};

  PlannedEvent? _event;
  Object? _error;
  int _version = 0;
  bool _changed = false;
  String _statusFilter = 'All';
  String _search = '';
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
      final event = await EventApi.instance.event(widget.eventId);
      if (mounted) {
        setState(() {
          _event = event;
          _error = null;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  void _refresh() {
    _changed = true;
    setState(() => _version++);
    _load();
  }

  Future<void> _invite() async {
    await showInvitationFormSheet(
      context,
      eventId: widget.eventId,
      onCreated: (invitation) async {
        _refresh();
        showSuccessSnack(context, 'Invitation created for ${invitation.guestName}. Share it now.');
        await showInvitationSheet(context, invitation, manage: true);
      },
    );
  }

  Future<void> _scan() async {
    final code = await scanCode(context, title: 'Scan Invitation');
    if (code == null || !mounted) return;
    if (await runDoorCheck(context, code, eventId: widget.eventId)) _refresh();
  }

  Future<void> _setStatus(String status) async {
    final event = _event!;
    final (title, message, label) = switch (status) {
      'cancelled' => ('Cancel ${event.title}?', 'Invitations stop working at the door. Your security team is not moved.', 'Cancel Event'),
      'completed' => ('Mark as completed?', 'The event is over: the door closes and the numbers are kept.', 'Complete'),
      _ => ('Reopen ${event.title}?', 'Invitations work at the door again.', 'Reopen'),
    };
    if (!await confirmAction(context, title: title, message: message, confirmLabel: label, destructive: status == 'cancelled')) return;
    try {
      await EventApi.instance.updateEvent(event.id, status: status);
      if (!mounted) return;
      showSuccessSnack(context, 'Event is now $status.');
      _refresh();
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final event = _event;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _changed);
      },
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: Text(event?.title ?? 'Event'),
            actions: [
              if (event != null)
                PopupMenuButton<String>(
                  onSelected: (action) async {
                    if (action == 'edit') {
                      final saved = await Navigator.push<PlannedEvent>(context, MaterialPageRoute(builder: (_) => EventFormScreen(event: event)));
                      if (saved != null) _refresh();
                    } else {
                      await _setStatus(action);
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'edit', child: Text('Edit event')),
                    if (event.isActive) const PopupMenuItem(value: 'completed', child: Text('Mark as completed')),
                    if (event.isActive) const PopupMenuItem(value: 'cancelled', child: Text('Cancel event')),
                    if (!event.isActive) const PopupMenuItem(value: 'active', child: Text('Reopen event')),
                  ],
                ),
            ],
            bottom: const TabBar(
              indicatorColor: AppColors.brandRed,
              labelColor: AppColors.textPrimary,
              tabs: [Tab(text: 'Guest List'), Tab(text: 'Door Log')],
            ),
          ),
          floatingActionButton: event != null && event.isActive
              ? FloatingActionButton.extended(
                  onPressed: _invite,
                  backgroundColor: AppColors.brandRed,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  label: const Text('Invite Guest'),
                )
              : null,
          body: event == null
              ? Center(
                  child: _error == null
                      ? const CircularProgressIndicator(color: AppColors.brandRed)
                      : Padding(padding: const EdgeInsets.all(20), child: EmptyState.error(_error!, onRetry: _load)),
                )
              : TabBarView(
                  children: [
                    Column(
                      children: [
                        _summary(event),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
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
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: FilterChips(labels: _statusFilters.keys.toList(), selected: _statusFilter, onSelected: (f) => setState(() => _statusFilter = f)),
                        ),
                        Expanded(
                          child: PagedList<Invitation>(
                            reloadKey: '$_statusFilter|$_search|$_version',
                            padding: const EdgeInsets.fromLTRB(20, 10, 20, 90),
                            load: (page) => EventApi.instance.invitations(
                              widget.eventId,
                              status: _statusFilters[_statusFilter],
                              search: _search.isEmpty ? null : _search,
                              page: page,
                            ),
                            empty: const EmptyState(icon: Icons.mail_outline_rounded, title: 'No guests here', message: 'Tap "Invite Guest" to add your first guest.'),
                            itemBuilder: (context, invitation) => InvitationTile(
                              invitation: invitation,
                              onTap: () async {
                                if (await showInvitationSheet(context, invitation, manage: true)) _refresh();
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                    PagedList<DoorLogEntry>(
                      reloadKey: _version,
                      load: (page) => EventApi.instance.doorLogs(widget.eventId, page: page),
                      empty: const EmptyState(icon: Icons.door_front_door_outlined, title: 'Nobody at the door yet'),
                      itemBuilder: (context, log) => DoorLogTile(log: log),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _summary(PlannedEvent event) {
    final stats = event.stats;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${formatEventDate(event.startsAt)} • ${event.venue}', style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: StatsCard(label: 'Arrived', value: '${stats.checkedInPeople}', valueColor: AppColors.success, subtext: '${stats.checkedInInvitations} invitations')),
              const SizedBox(width: 8),
              Expanded(child: StatsCard(label: 'Expected', value: '${stats.expectedPeople}', subtext: '${stats.expectedInvitations} invitations')),
              const SizedBox(width: 8),
              Expanded(child: StatsCard(label: 'Places Left', value: '${stats.spacesLeft}', subtext: 'of ${event.capacity}')),
            ],
          ),
          if (event.isActive) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _scan,
              icon: const Icon(Icons.qr_code_scanner_rounded, color: AppColors.brandRed),
              label: const Text('Check In Guests at the Door', style: TextStyle(color: AppColors.textPrimary)),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
            ),
          ],
        ],
      ),
    );
  }
}
