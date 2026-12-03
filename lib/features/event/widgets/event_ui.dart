import 'package:flutter/material.dart';
import '../../../core/services/qr_share_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/detail_widgets.dart';
import '../../../core/widgets/list_ui.dart';
import '../../auth/auth_flow.dart';
import '../data/event_api.dart';
import '../data/event_models.dart';
import 'invitation_form_sheet.dart';

export '../../../core/widgets/detail_widgets.dart';
export '../../../core/widgets/list_ui.dart';

/// "Sat 18 Dec, 5:00 PM"
String formatEventDate(DateTime t) {
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${days[t.weekday - 1]} ${t.day} ${months[t.month - 1]} ${t.year}, ${formatPassTime(t)}';
}

/// One event: title, kind, when and where, status, and how many have arrived.
class EventCard extends StatelessWidget {
  final PlannedEvent event;
  final VoidCallback? onTap;

  const EventCard({super.key, required this.event, this.onTap});

  @override
  Widget build(BuildContext context) {
    final stats = event.stats;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(color: AppColors.brandRed.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
                    child: Icon(eventTypeIcon(event.type), color: AppColors.brandRed, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(event.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15.5)),
                        Text(event.typeLabel, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                  Pill(event.status[0].toUpperCase() + event.status.substring(1), event.statusColor),
                ],
              ),
              const SizedBox(height: 12),
              _line(Icons.schedule_rounded, formatEventDate(event.startsAt)),
              _line(Icons.place_outlined, event.venue),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: stats.arrivalRate,
                  minHeight: 7,
                  backgroundColor: AppColors.border,
                  color: AppColors.success,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${stats.checkedInPeople} of ${stats.invitedPeople} guests arrived • ${stats.spacesLeft} of ${event.capacity} places left',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _line(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(top: 3),
        child: Row(
          children: [
            Icon(icon, size: 15, color: AppColors.textSecondary),
            const SizedBox(width: 6),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
          ],
        ),
      );
}

/// One guest on the list.
class InvitationTile extends StatelessWidget {
  final Invitation invitation;
  final VoidCallback? onTap;

  const InvitationTile({super.key, required this.invitation, this.onTap});

  @override
  Widget build(BuildContext context) {
    final category = categoryColor(invitation.category);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: category.withValues(alpha: 0.15),
          child: Text(
            invitation.category != 'regular'
                ? invitation.categoryLabel
                : (invitation.guestName.trim().isEmpty ? '?' : invitation.guestName.trim()[0].toUpperCase()),
            style: TextStyle(color: category, fontWeight: FontWeight.bold, fontSize: invitation.category == 'regular' ? 16 : 11),
          ),
        ),
        title: Text(invitation.guestName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(
          [
            invitation.code,
            if (invitation.guestsAllowed > 0) '+${invitation.guestsAllowed}',
            if (invitation.tableAssignment != null) 'Table ${invitation.tableAssignment}',
          ].join(' • '),
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        trailing: Pill(invitation.statusLabel, invitation.statusColor),
      ),
    );
  }
}

/// One event at the door.
class DoorLogTile extends StatelessWidget {
  final DoorLogEntry log;

  const DoorLogTile({super.key, required this.log});

  @override
  Widget build(BuildContext context) {
    final color = log.isDenied ? AppColors.error : (log.isUndo ? AppColors.pending : AppColors.success);
    final icon = log.isDenied ? Icons.block_rounded : (log.isUndo ? Icons.undo_rounded : Icons.how_to_reg_rounded);
    final who = log.guestName ?? 'Code ${log.code}';
    final title = log.isDenied ? 'Refused: $who' : (log.isUndo ? 'Check-in undone: $who' : 'Checked in: $who');
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: log.isDenied ? AppColors.error.withValues(alpha: 0.35) : AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5))),
                    Text(formatMoment(log.time), style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  [
                    if (log.category != null) guestCategories[log.category] ?? log.category!,
                    if (log.guestsAllowed > 0) '+${log.guestsAllowed}',
                    if (log.tableAssignment != null) 'Table ${log.tableAssignment}',
                    'by ${log.officerName}',
                  ].join(' • '),
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                if (log.reasonText != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(log.reasonText!, style: const TextStyle(fontSize: 12, color: AppColors.error)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows an invitation: QR, details, sharing it with the guest, and for the
/// organiser ([manage]) editing, cancelling or undoing a check-in.
/// Returns true when it changed.
Future<bool> showInvitationSheet(BuildContext context, Invitation invitation, {bool manage = false}) async {
  final changed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _InvitationSheet(invitation: invitation, manage: manage),
  );
  return changed ?? false;
}

class _InvitationSheet extends StatefulWidget {
  final Invitation invitation;
  final bool manage;

  const _InvitationSheet({required this.invitation, required this.manage});

  @override
  State<_InvitationSheet> createState() => _InvitationSheetState();
}

class _InvitationSheetState extends State<_InvitationSheet> {
  bool _busy = false;

  Future<void> _run(Future<String> Function() action) async {
    setState(() => _busy = true);
    try {
      final message = await action();
      if (!mounted) return;
      showSuccessSnack(context, message);
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final invitation = widget.invitation;
    final usable = invitation.status == 'invited';
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text(invitation.guestName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                Pill(invitation.statusLabel, invitation.statusColor),
              ],
            ),
            const SizedBox(height: 16),
            Center(child: CodeQr(data: invitation.qrData, code: invitation.code, faded: !usable)),
            const SizedBox(height: 16),
            DetailsBox(rows: {
              if (invitation.eventTitle != null) 'Event': invitation.eventTitle!,
              'Category': invitation.categoryLabel,
              'Admits': invitation.partyLabel.replaceFirst('Admits ', ''),
              if (invitation.tableAssignment != null) 'Table': invitation.tableAssignment!,
              if (invitation.phone != null) 'Phone': invitation.phone!,
              if (invitation.email != null) 'Email': invitation.email!,
              if (invitation.notes != null) 'Notes': invitation.notes!,
              if (invitation.checkedInAt != null) 'Arrived': formatMoment(invitation.checkedInAt!),
              if (invitation.checkedInByName != null) 'Let in by': invitation.checkedInByName!,
            }),
            const SizedBox(height: 16),
            if (_busy) const Center(child: CircularProgressIndicator(color: AppColors.brandRed)),
            if (!_busy && usable)
              ElevatedButton.icon(
                onPressed: () async {
                  try {
                    await QrShareService.shareQrJpeg(
                      qrData: invitation.qrData,
                      code: invitation.code,
                      title: invitation.eventTitle ?? 'Event Invitation',
                      subtitle: '${invitation.guestName} • ${invitation.categoryLabel}',
                      footer: invitation.partyLabel,
                      fileName: 'invitation-${invitation.code}',
                      text: invitation.shareText(),
                      subject: 'Your invitation',
                    );
                  } catch (error) {
                    if (mounted) showErrorSnack(context, error);
                  }
                },
                icon: const Icon(Icons.share_rounded, size: 18),
                label: const Text('Share with Guest'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brandRed,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            if (!_busy && widget.manage && usable) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final edited = await showInvitationFormSheet(context, eventId: invitation.eventId!, invitation: invitation);
                        if (edited && context.mounted) Navigator.pop(context, true);
                      },
                      icon: const Icon(Icons.edit_rounded),
                      label: const Text('Edit'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        if (await confirmAction(context, title: 'Cancel invitation?', message: '${invitation.guestName} will be refused at the door.', confirmLabel: 'Cancel It')) {
                          await _run(() async {
                            await EventApi.instance.cancelInvitation(invitation.id);
                            return 'Invitation cancelled.';
                          });
                        }
                      },
                      icon: const Icon(Icons.block_rounded, color: AppColors.error),
                      label: const Text('Cancel', style: TextStyle(color: AppColors.error)),
                    ),
                  ),
                ],
              ),
            ],
            if (!_busy && widget.manage && invitation.status == 'checked_in')
              OutlinedButton.icon(
                onPressed: () async {
                  if (await confirmAction(
                    context,
                    title: 'Undo check-in?',
                    message: 'Use this only if ${invitation.guestName} was checked in by mistake. The invitation becomes usable again.',
                    confirmLabel: 'Undo',
                  )) {
                    await _run(() => EventApi.instance.undoCheckIn(invitation.id));
                  }
                },
                icon: const Icon(Icons.undo_rounded),
                label: const Text('Undo Check-in'),
              ),
          ],
        ),
      ),
    );
  }
}

/// The door check for one scanned or typed invitation code: shows whose it
/// is and whether it may be used, then checks them in or refuses. Every
/// outcome is logged. The organiser passes the event being checked into.
/// Returns true when something changed.
Future<bool> runDoorCheck(BuildContext context, String code, {int? eventId}) async {
  final navigator = Navigator.of(context);
  showWaiting(context);
  DoorLookup lookup;
  String? autoCheckedInMessage;
  try {
    lookup = await EventApi.instance.lookup(code, eventId: eventId);
    if (lookup.invitation != null && lookup.canCheckIn) {
      autoCheckedInMessage = await EventApi.instance.checkIn(lookup.invitation!.id);
    }
  } catch (error) {
    navigator.pop();
    if (context.mounted) showErrorSnack(context, error);
    return false;
  }
  navigator.pop();
  if (!context.mounted) return false;
  final changed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _DoorSheet(lookup: lookup, autoCheckedInMessage: autoCheckedInMessage),
  );
  return (changed ?? false) || autoCheckedInMessage != null || !lookup.canCheckIn;
}

class _DoorSheet extends StatefulWidget {
  final DoorLookup lookup;
  final String? autoCheckedInMessage;

  const _DoorSheet({required this.lookup, this.autoCheckedInMessage});

  @override
  State<_DoorSheet> createState() => _DoorSheetState();
}

class _DoorSheetState extends State<_DoorSheet> {
  bool _busy = false;

  Future<void> _act(Future<String> Function() action) async {
    setState(() => _busy = true);
    try {
      final message = await action();
      if (!mounted) return;
      showSuccessSnack(context, message);
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    }
    if (mounted) Navigator.pop(context, true);
  }

  Future<void> _refuse(Invitation invitation) async {
    const reasons = ['Guest does not match the invitation', 'Too many people with the guest', 'Dress code or conduct', 'Other'];
    final reason = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(padding: EdgeInsets.all(16), child: Text('Why are you refusing?', style: TextStyle(fontWeight: FontWeight.bold))),
            for (final reason in reasons) ListTile(title: Text(reason), onTap: () => Navigator.pop(context, reason)),
          ],
        ),
      ),
    );
    if (reason != null) await _act(() => EventApi.instance.deny(invitation.id, reason: reason));
  }

  @override
  Widget build(BuildContext context) {
    final lookup = widget.lookup;
    final autoMessage = widget.autoCheckedInMessage;
    final autoCheckedIn = autoMessage != null;
    final invitation = lookup.invitation;
    final ok = lookup.canCheckIn || autoCheckedIn;
    final color = ok ? AppColors.success : AppColors.error;
    final title = autoCheckedIn
        ? 'Guest Checked In'
        : switch (lookup.verdict) {
            'valid' => 'Welcome!',
            'already_checked_in' => 'Already Checked In',
            'cancelled' => 'Invitation Cancelled',
            'wrong_event' => 'Wrong Event',
            'event_not_active' => 'Event Not Active',
            _ => 'Not Recognised',
          };
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.13), shape: BoxShape.circle),
                child: Icon(ok ? Icons.how_to_reg_rounded : Icons.gpp_bad_rounded, color: color, size: 42),
              ),
            ),
            const SizedBox(height: 12),
            Text(title, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color), textAlign: TextAlign.center),
            const SizedBox(height: 4),
            Text(autoMessage ?? lookup.message, style: const TextStyle(color: AppColors.textSecondary), textAlign: TextAlign.center),
            if (invitation != null) ...[
              const SizedBox(height: 16),
              DetailsBox(rows: {
                'Guest': invitation.guestName,
                'Category': invitation.categoryLabel,
                'Admits': invitation.partyLabel.replaceFirst('Admits ', ''),
                if (invitation.tableAssignment != null) 'Table': invitation.tableAssignment!,
                if (invitation.notes != null) 'Notes': invitation.notes!,
                if (invitation.checkedInAt != null) 'Arrived': formatMoment(invitation.checkedInAt!),
                if (invitation.checkedInByName != null) 'Let in by': invitation.checkedInByName!,
                if (invitation.eventTitle != null) 'Event': invitation.eventTitle!,
              }),
            ],
            const SizedBox(height: 20),
            if (_busy)
              const Center(child: CircularProgressIndicator(color: AppColors.brandRed))
            else if (autoCheckedIn)
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Done'),
              )
            else if (ok && invitation != null) ...[
              ElevatedButton.icon(
                onPressed: () => _act(() => EventApi.instance.checkIn(invitation.id)),
                icon: const Icon(Icons.how_to_reg_rounded),
                label: Text(invitation.guestsAllowed > 0 ? 'Check In (${invitation.guestsAllowed + 1} people)' : 'Check In'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => _refuse(invitation),
                icon: const Icon(Icons.block_rounded, color: AppColors.error),
                label: const Text('Refuse Entry', style: TextStyle(color: AppColors.error)),
                style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.error), minimumSize: const Size.fromHeight(48)),
              ),
            ] else
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                child: const Text('Done'),
              ),
          ],
        ),
      ),
    );
  }
}
