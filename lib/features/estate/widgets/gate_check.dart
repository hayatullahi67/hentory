import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/list_ui.dart';
import '../../auth/auth_flow.dart';
import '../data/estate_api.dart';
import '../data/estate_models.dart';

/// The whole check at the gate for one scanned or typed code:
/// 1. asks the backend what the code is (nothing is let in yet);
/// 2. shows the officer the verdict and the visitor's details;
/// 3. lets them admit or refuse, or, for an exit code, let the visitor out.
/// Every outcome is written to the gate log.
/// Returns true when something changed (a visitor admitted, refused or let out).
Future<bool> runGateCheck(BuildContext context, String code) async {
  final navigator = Navigator.of(context);
  showWaiting(context);
  GateLookup lookup;
  String? autoMessage;
  try {
    lookup = await EstateApi.instance.lookup(code);
    if (lookup.pass != null && lookup.canAdmit) {
      autoMessage = await EstateApi.instance.admit(lookup.pass!.id);
    } else if (lookup.pass != null && lookup.canLetOut) {
      autoMessage = await EstateApi.instance.letOut(lookup.pass!.id, code);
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
    builder: (_) => _GateResultSheet(lookup: lookup, code: code, autoMessage: autoMessage),
  );
  return (changed ?? false) || autoMessage != null;
}

class _GateResultSheet extends StatefulWidget {
  final GateLookup lookup;

  /// What the officer scanned or typed; an exit code is sent back to let the visitor out.
  final String code;

  /// Non-null when scanning automatically checked the visitor in or out.
  final String? autoMessage;

  const _GateResultSheet({required this.lookup, required this.code, this.autoMessage});

  @override
  State<_GateResultSheet> createState() => _GateResultSheetState();
}

class _GateResultSheetState extends State<_GateResultSheet> {
  bool _busy = false;

  Future<void> _decide({required bool admit}) async {
    final pass = widget.lookup.pass!;
    String? reason;
    if (!admit) {
      reason = await _askReason();
      if (reason == null) return;
    }
    setState(() => _busy = true);
    try {
      final message = admit
          ? await EstateApi.instance.admit(pass.id)
          : await EstateApi.instance.deny(pass.id, reason: reason);
      if (!mounted) return;
      showSuccessSnack(context, message);
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      showErrorSnack(context, error);
      // The code may have been used or expired meanwhile: the log has it anyway.
      Navigator.pop(context, true);
    }
  }

  Future<void> _letOut() async {
    setState(() => _busy = true);
    try {
      final message = await EstateApi.instance.letOut(widget.lookup.pass!.id, widget.code);
      if (!mounted) return;
      showSuccessSnack(context, message);
    } catch (error) {
      // The exit code may have expired or been replaced meanwhile: the log has it anyway.
      if (mounted) showErrorSnack(context, error);
    }
    if (mounted) Navigator.pop(context, true);
  }

  Future<String?> _askReason() {
    const reasons = ['Visitor not recognised', 'Host not available', 'Suspicious behaviour', 'Other'];
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Why are you refusing entry?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            ),
            for (final reason in reasons)
              ListTile(
                title: Text(reason, style: const TextStyle(color: AppColors.textPrimary)),
                onTap: () => Navigator.pop(context, reason),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lookup = widget.lookup;
    final autoMessage = widget.autoMessage;
    final autoCompleted = autoMessage != null;
    final pass = lookup.pass;
    final ok = lookup.canAdmit || lookup.canLetOut || autoCompleted;
    final color = ok ? AppColors.success : (lookup.verdict == 'not_yet_valid' ? AppColors.pending : AppColors.error);
    final icon = ok
        ? (lookup.isExit ? Icons.logout_rounded : Icons.verified_rounded)
        : (lookup.verdict == 'not_yet_valid' ? Icons.schedule_rounded : Icons.gpp_bad_rounded);
    final title = autoCompleted
        ? (lookup.isExit ? 'Visitor Checked Out' : 'Visitor Checked In')
        : lookup.isExit
            ? switch (lookup.verdict) {
                'valid' => 'Valid Exit Code',
                'expired' => 'Exit Code Expired',
                _ => 'Already Left',
              }
            : switch (lookup.verdict) {
                'valid' => 'Valid Code',
                'not_yet_valid' => 'Not Valid Yet',
                'expired' => 'Code Expired',
                'already_used' => pass?.status == PassStatus.checkedIn ? 'Visitor Is Inside' : 'Already Used',
                'revoked' => 'Code Revoked',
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
                child: Icon(icon, color: color, size: 42),
              ),
            ),
            const SizedBox(height: 14),
            Text(title, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color), textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(autoMessage ?? lookup.message, style: const TextStyle(color: AppColors.textSecondary), textAlign: TextAlign.center),
            if (pass != null) ...[
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    _row('Visitor', pass.visitorName),
                    if (pass.phone != null) _row('Phone', pass.phone!),
                    _row(lookup.isExit ? 'Visited' : 'Going to', pass.house.label),
                    if (pass.hostName != null) _row('Host', pass.hostName!),
                    _row('Purpose', pass.purpose.label),
                    if (lookup.isExit) ...[
                      if (pass.checkedInAt != null) _row('Arrived', formatMoment(pass.checkedInAt!)),
                      if (pass.checkedOutAt != null) _row('Left', formatMoment(pass.checkedOutAt!)),
                    ] else ...[
                      _row('Valid', pass.windowText),
                      _row('Code by', '${pass.createdByName} (${pass.createdByRoleLabel})'),
                      _row('Code', pass.code),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            if (autoCompleted)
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
            else if (lookup.canLetOut && pass != null)
              ElevatedButton.icon(
                onPressed: _busy ? null : _letOut,
                icon: _busy
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.logout_rounded),
                label: const Text('Let Visitor Out'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              )
            else if (lookup.canAdmit && pass != null) ...[
              ElevatedButton.icon(
                onPressed: _busy ? null : () => _decide(admit: true),
                icon: _busy
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.login_rounded),
                label: const Text('Let Visitor In'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _decide(admit: false),
                icon: const Icon(Icons.block_rounded, color: AppColors.error),
                label: const Text('Refuse Entry', style: TextStyle(color: AppColors.error)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.error),
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ] else
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Done'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 80, child: Text(label, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary))),
            Expanded(child: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary))),
          ],
        ),
      );
}
