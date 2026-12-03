import 'package:flutter/material.dart';
import '../../../core/services/account_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/private_photo.dart';
import '../../auth/auth_flow.dart';
import '../data/school_api.dart';
import '../data/school_models.dart';
import 'school_ui.dart';

/// The whole check at the school gate for one scanned or typed code:
/// a student's card (arriving, or leaving alone or by bus) or a parent's
/// pickup pass. Shows the child's photo so the officer can compare, then
/// lets them check in, release or refuse. Every outcome is logged.
/// Returns true when something changed.
Future<bool> runSchoolGateCheck(BuildContext context, String code) async {
  final navigator = Navigator.of(context);
  showWaiting(context);
  SchoolGateLookup lookup;
  String? autoCheckedInMessage;
  try {
    lookup = await SchoolApi.instance.lookup(code);
    if (lookup.student != null && lookup.canCheckIn) {
      autoCheckedInMessage = await SchoolApi.instance.checkIn(lookup.student!.id);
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
    builder: (_) => _SchoolGateSheet(lookup: lookup, autoCheckedInMessage: autoCheckedInMessage),
  );
  // A refused code or automatic check-in is logged at once, so the lists change even then.
  return (changed ?? false) || autoCheckedInMessage != null || !lookup.canAct;
}

class _SchoolGateSheet extends StatefulWidget {
  final SchoolGateLookup lookup;
  final String? autoCheckedInMessage;

  const _SchoolGateSheet({required this.lookup, this.autoCheckedInMessage});

  @override
  State<_SchoolGateSheet> createState() => _SchoolGateSheetState();
}

class _SchoolGateSheetState extends State<_SchoolGateSheet> {
  bool _busy = false;

  Future<void> _act(Future<String> Function() action) async {
    setState(() => _busy = true);
    try {
      final message = await action();
      if (!mounted) return;
      showSuccessSnack(context, message);
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      showErrorSnack(context, error);
      Navigator.pop(context, true);
    }
  }

  Future<void> _refuse(PickupPass pass) async {
    const reasons = ['Collector does not match', 'No valid ID shown', 'Parent asked to stop', 'Other'];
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
    if (reason == null) return;
    await _act(() => SchoolApi.instance.denyPickup(pass.id, reason: reason));
  }

  @override
  Widget build(BuildContext context) {
    final lookup = widget.lookup;
    final autoMessage = widget.autoCheckedInMessage;
    final autoCheckedIn = autoMessage != null;
    final student = lookup.student;
    final pass = lookup.pickupPass;
    final ok = lookup.canAct || autoCheckedIn;
    final color = ok ? AppColors.success : AppColors.error;
    final firstName = (student?.fullName ?? '').trim().split(RegExp(r'\s+')).first;
    final schoolName = AccountService.instance.activeMembership?.organization.name;
    final title = autoCheckedIn
        ? (firstName.isEmpty ? 'Welcome!' : 'Welcome, $firstName!')
        : switch (lookup.kind) {
            'pickup_pass' => ok ? 'Valid Pickup Pass' : 'Pickup Refused',
            'student' => ok ? (lookup.canCheckIn ? 'Student Arriving' : 'Student Leaving') : 'Cannot Pass',
            _ => 'Not Recognised',
          };
    final subtitle = autoCheckedIn
        ? (schoolName != null && schoolName.isNotEmpty
            ? 'Checked in to $schoolName.'
            : 'Checked in to school.')
        : lookup.message;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(ok ? Icons.verified_rounded : Icons.gpp_bad_rounded, color: color, size: 30),
                const SizedBox(width: 10),
                Expanded(child: Text(title, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color))),
              ],
            ),
            const SizedBox(height: 6),
            Text(subtitle, style: const TextStyle(color: AppColors.textSecondary)),
            if (student != null) ...[
              const SizedBox(height: 18),
              Row(
                children: [
                  PrivatePhoto(url: student.photoUrl, initials: student.initials, radius: 40),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(student.fullName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                        Text(student.className, style: const TextStyle(color: AppColors.textSecondary)),
                        const SizedBox(height: 6),
                        Pill(student.today.label, student.today.color),
                      ],
                    ),
                  ),
                ],
              ),
              if (student.photoUrl == null)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('No photo on file: check the student\'s identity another way.', style: TextStyle(fontSize: 12, color: AppColors.pending)),
                ),
            ],
            if (pass != null) ...[
              const SizedBox(height: 16),
              DetailsBox(rows: {
                'Collector': '${pass.collectorName} (${pass.relationshipLabel})',
                'Phone': pass.collectorPhone,
                'Valid': pass.windowText,
                if (pass.parentName != null) 'From parent': pass.parentName!,
                if (pass.notes != null && pass.notes!.isNotEmpty) 'Notes': pass.notes!,
              }),
            ] else if (student != null) ...[
              const SizedBox(height: 16),
              DetailsBox(rows: {
                'Leaves by': student.releaseMode.label,
                if (student.parentName != null) 'Parent': student.parentName!,
                if (student.parentPhone != null) 'Parent phone': student.parentPhone!,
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
            else if (student != null && lookup.canCheckIn)
              _button('Check In', Icons.login_rounded, AppColors.success, () => _act(() => SchoolApi.instance.checkIn(student.id)))
            else if (student != null && pass != null && lookup.canRelease) ...[
              _button('Release to ${pass.collectorName.split(' ').first}', Icons.logout_rounded, AppColors.success,
                  () => _act(() => SchoolApi.instance.release(student.id, pickupPassId: pass.id))),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => _refuse(pass),
                icon: const Icon(Icons.block_rounded, color: AppColors.error),
                label: const Text('Refuse', style: TextStyle(color: AppColors.error)),
                style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.error), minimumSize: const Size.fromHeight(48)),
              ),
            ] else if (student != null && lookup.canRelease)
              _button(
                student.releaseMode == ReleaseMode.schoolBus ? 'Release to School Bus' : 'Release (Leaves Alone)',
                Icons.logout_rounded,
                AppColors.success,
                () => _act(() => SchoolApi.instance.release(student.id)),
              )
            else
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

  Widget _button(String label, IconData icon, Color color, VoidCallback onPressed) => ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
}
