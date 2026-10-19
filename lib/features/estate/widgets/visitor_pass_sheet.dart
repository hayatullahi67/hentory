import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/services/account_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/auth_flow.dart';
import '../data/estate_api.dart';
import '../data/estate_models.dart';
import 'estate_ui.dart';

/// Shows a visitor code: the real QR the gate scans, the typed code, the
/// details, and buttons to share it with the visitor or revoke it.
/// Returns true when the code was revoked.
Future<bool> showVisitorPassSheet(BuildContext context, VisitorPass pass, {bool canRevoke = false}) async {
  final revoked = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _VisitorPassSheet(pass: pass, canRevoke: canRevoke),
  );
  return revoked ?? false;
}

class _VisitorPassSheet extends StatefulWidget {
  final VisitorPass pass;
  final bool canRevoke;

  const _VisitorPassSheet({required this.pass, required this.canRevoke});

  @override
  State<_VisitorPassSheet> createState() => _VisitorPassSheetState();
}

class _VisitorPassSheetState extends State<_VisitorPassSheet> {
  bool _revoking = false;

  Future<void> _share() async {
    final organization = AccountService.instance.activeMembership?.organization;
    final estate = organization?.name ?? 'the estate';
    await SharePlus.instance.share(ShareParams(
      text: widget.pass.shareText(estateName: estate, estateAddress: organization?.address, city: organization?.city),
      subject: 'Your visitor code for $estate',
    ));
  }

  Future<void> _revoke() async {
    final pass = widget.pass;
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
    final pass = widget.pass;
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
            if (widget.canRevoke && pass.canRevoke) ...[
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
