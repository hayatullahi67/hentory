import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../core/services/account_service.dart';
import '../../../core/services/qr_share_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/auth_flow.dart';
import '../data/estate_api.dart';
import '../data/estate_models.dart';
import 'estate_ui.dart';

/// Shows a visitor code: the real QR the gate scans, the typed code, the
/// details, and buttons to share it with the visitor or revoke it.
/// [canManage] is for the resident and the admin: they can also revoke the
/// code and, while the visitor is inside, make the exit code they leave with.
/// Returns true when something changed (revoked, or an exit code made).
Future<bool> showVisitorPassSheet(BuildContext context, VisitorPass pass, {bool canManage = false}) async {
  // Set by the sheet itself, so a change counts however the sheet is closed
  // (button, back, tap outside or swipe down).
  final changed = ValueNotifier(false);
  final revoked = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _VisitorPassSheet(pass: pass, canManage: canManage, changed: changed),
  );
  // Not disposed: an exit code may still be arriving after the sheet closed.
  return (revoked ?? false) || changed.value;
}

class _VisitorPassSheet extends StatefulWidget {
  final VisitorPass pass;
  final bool canManage;
  final ValueNotifier<bool> changed;

  const _VisitorPassSheet({required this.pass, required this.canManage, required this.changed});

  @override
  State<_VisitorPassSheet> createState() => _VisitorPassSheetState();
}

class _VisitorPassSheetState extends State<_VisitorPassSheet> {
  late VisitorPass _pass = widget.pass;
  bool _revoking = false;
  bool _makingExitCode = false;

  String get _estateName => AccountService.instance.activeMembership?.organization.name ?? 'the estate';

  Future<void> _share() async {
    final organization = AccountService.instance.activeMembership?.organization;
    try {
      await QrShareService.shareQrJpeg(
        qrData: _pass.qrData,
        code: _pass.code,
        title: 'Visitor Pass',
        subtitle: '${_pass.visitorName} • ${_pass.house.label}',
        footer: '$_estateName • ${_pass.windowText}',
        fileName: 'visitor-pass-${_pass.code}',
        text: _pass.shareText(estateName: _estateName, estateAddress: organization?.address, city: organization?.city),
        subject: 'Your visitor code for $_estateName',
      );
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    }
  }

  Future<void> _shareExitCode() async {
    if (_pass.exitQrData == null || _pass.exitCode == null) return;
    try {
      await QrShareService.shareQrJpeg(
        qrData: _pass.exitQrData!,
        code: _pass.exitCode!,
        title: 'Exit Code',
        subtitle: '${_pass.visitorName} • ${_pass.house.label}',
        footer: _pass.exitCodeValidTo != null
            ? '$_estateName • Valid until ${formatPassTime(_pass.exitCodeValidTo!.toLocal())}'
            : _estateName,
        fileName: 'exit-code-${_pass.exitCode}',
        text: _pass.exitShareText(estateName: _estateName),
        subject: 'Your exit code for $_estateName',
      );
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    }
  }

  Future<void> _makeExitCode() async {
    // Making a new one while the old one still works replaces it: check first.
    if (_pass.exitCodeWorksAt(DateTime.now())) {
      final sure = await confirmAction(
        context,
        title: 'New Exit Code',
        message: 'The current exit code will stop working. Send the new one to ${_pass.visitorName}.',
        confirmLabel: 'Make New Code',
        destructive: false,
      );
      if (!sure || !mounted) return;
    }
    setState(() => _makingExitCode = true);
    try {
      final updated = await EstateApi.instance.createExitCode(_pass.id);
      widget.changed.value = true;
      if (!mounted) return;
      setState(() => _pass = updated);
      showSuccessSnack(context, 'Exit code ready. Share it with ${updated.visitorName}.');
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _makingExitCode = false);
    }
  }

  Future<void> _revoke() async {
    final pass = _pass;
    final sure = await confirmAction(
      context,
      title: 'Revoke Visitor Code',
      message: 'The code for ${pass.visitorName} will stop working at the gate straight away.',
      confirmLabel: 'Revoke',
    );
    if (!sure || !mounted) return;
    setState(() => _revoking = true);
    try {
      await EstateApi.instance.revokePass(pass.id);
      if (!mounted) return;
      showSuccessSnack(context, 'The code for ${pass.visitorName} was revoked.');
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _revoking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pass = _pass;
    final usable = pass.status == PassStatus.active;
    return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              Row(
                children: [
                  const Expanded(
                    child: Text('Visitor Entry Code', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                  ),
                  PassStatusBadge(pass.status),
                ],
              ),
              const SizedBox(height: 16),
              if (widget.canManage && pass.canGetExitCode) ...[
                _exitCodeCard(pass),
                const SizedBox(height: 18),
              ],
              Center(
                child: Opacity(
                  opacity: usable ? 1 : 0.35,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                    child: QrImageView(data: pass.qrData, size: 200, backgroundColor: Colors.white),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Center(
                child: SelectableText(
                  pass.code,
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: 6, color: AppColors.textPrimary),
                ),
              ),
              const Center(
                child: Text('The gate can scan the QR or type this code', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ),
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
                    _row('Purpose', pass.purpose.label),
                    _row('Address', pass.house.label),
                    if (pass.hostName != null) _row('Host', pass.hostName!),
                    _row('Valid', pass.windowText),
                    _row('Created by', '${pass.createdByName} (${pass.createdByRoleLabel})'),
                    if (pass.checkedInAt != null) _row('Arrived', formatMoment(pass.checkedInAt!)),
                    if (pass.admittedByName != null) _row('Let in by', pass.admittedByName!),
                    if (pass.checkedOutAt != null) _row('Left', formatMoment(pass.checkedOutAt!)),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              if (usable)
                ElevatedButton.icon(
                  onPressed: _share,
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: const Text('Share with Visitor'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.brandRed,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              if (widget.canManage && pass.canRevoke) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _revoking ? null : _revoke,
                  icon: _revoking
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.error))
                      : const Icon(Icons.block_rounded, size: 18, color: AppColors.error),
                  label: const Text('Revoke Code', style: TextStyle(color: AppColors.error)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.error),
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ],
          ),
        ),
    );
  }

  /// While the visitor is inside: their exit code, or a button to make one.
  Widget _exitCodeCard(VisitorPass pass) {
    final works = pass.exitCodeWorksAt(DateTime.now());
    final expired = pass.exitCode != null && !works;
    final spinner = const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: works ? AppColors.success : AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.logout_rounded, size: 20, color: works ? AppColors.success : AppColors.textSecondary),
              const SizedBox(width: 8),
              const Text('Exit Code', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
            ],
          ),
          const SizedBox(height: 8),
          if (works) ...[
            Center(
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                child: QrImageView(data: pass.exitQrData!, size: 170, backgroundColor: Colors.white),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: SelectableText(
                pass.exitCode!,
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 6, color: AppColors.textPrimary),
              ),
            ),
            Center(
              child: Text(
                'Works once, until ${formatPassTime(pass.exitCodeValidTo!.toLocal())}',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: _shareExitCode,
              icon: const Icon(Icons.share_rounded, size: 18),
              label: const Text('Share Exit Code'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.success,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            TextButton(
              onPressed: _makingExitCode ? null : _makeExitCode,
              child: const Text('Make a new exit code'),
            ),
          ] else ...[
            Text(
              expired
                  ? 'The last exit code has expired. Make a new one when ${pass.visitorName} is ready to leave.'
                  : '${pass.visitorName} is inside. When they are ready to leave, make an exit code and send it to them. The gate checks it before letting them out.',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: _makingExitCode ? null : _makeExitCode,
              icon: _makingExitCode ? spinner : const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Create Exit Code'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brandRed,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 90, child: Text(label, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary))),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          ),
        ],
      ),
    );
  }
}
