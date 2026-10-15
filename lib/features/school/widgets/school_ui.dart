import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/services/account_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/list_ui.dart';
import '../../../core/widgets/private_photo.dart';
import '../../auth/auth_flow.dart';
import '../data/school_api.dart';
import '../data/school_models.dart';

export '../../../core/widgets/list_ui.dart';

/// A small coloured pill.
class Pill extends StatelessWidget {
  final String text;
  final Color color;

  const Pill(this.text, this.color, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(20)),
      child: Text(text, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold)),
    );
  }
}

/// One student in a list, with today's status.
class StudentTile extends StatelessWidget {
  final Student student;
  final VoidCallback? onTap;
  final Widget? trailing;

  const StudentTile({super.key, required this.student, this.onTap, this.trailing});

  @override
  Widget build(BuildContext context) {
    final pending = !student.isActive;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: onTap,
        leading: PrivatePhoto(url: student.photoUrl, initials: student.initials, radius: 22),
        title: Text(student.fullName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(
          '${student.className} • ${pending ? student.statusLabel : student.today.label}',
          style: TextStyle(fontSize: 12, color: pending ? AppColors.pending : student.today.color),
        ),
        trailing: trailing ?? const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
      ),
    );
  }
}

/// One pickup pass in a list.
class PickupPassTile extends StatelessWidget {
  final PickupPass pass;
  final VoidCallback? onTap;

  const PickupPassTile({super.key, required this.pass, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(10)),
          child: Icon(Icons.qr_code_2_rounded, color: pass.statusColor),
        ),
        title: Text('${pass.collectorName} (${pass.relationshipLabel})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(
          'For ${pass.studentName} • ${pass.code}\n${pass.windowText}',
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.35),
        ),
        isThreeLine: true,
        trailing: Pill(pass.statusLabel, pass.statusColor),
      ),
    );
  }
}

/// One event at the school gate.
class SchoolGateLogTile extends StatelessWidget {
  final SchoolGateLogEntry log;

  const SchoolGateLogTile({super.key, required this.log});

  @override
  Widget build(BuildContext context) {
    final color = log.isDenied ? AppColors.error : (log.isRelease ? AppColors.textSecondary : AppColors.success);
    final icon = log.isDenied ? Icons.block_rounded : (log.isRelease ? Icons.logout_rounded : Icons.login_rounded);
    final who = log.studentName ?? 'Code ${log.code}';
    final title = log.isDenied ? 'Refused: $who' : '${log.isRelease ? 'Left school' : 'Arrived'}: $who';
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
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 18),
          ),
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
                if (log.className != null) _line(Icons.class_outlined, log.className!),
                if (log.collectorName != null) _line(Icons.person_pin_outlined, 'Collected by ${log.collectorName} (${log.collectorRelationship ?? 'other'})'),
                _line(Icons.shield_outlined, '${log.isDenied ? 'Refused' : 'Handled'} by ${log.officerName}'),
                if (log.reasonText != null) _line(Icons.info_outline_rounded, log.reasonText!, color: AppColors.error),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _line(IconData icon, String text, {Color color = AppColors.textSecondary}) => Padding(
        padding: const EdgeInsets.only(top: 3),
        child: Row(
          children: [
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 5),
            Expanded(child: Text(text, style: TextStyle(fontSize: 12, color: color))),
          ],
        ),
      );
}

/// A QR with its typed code underneath, on white so any camera reads it.
class CodeQr extends StatelessWidget {
  final String data;
  final String code;
  final bool faded;
  final double size;

  const CodeQr({super.key, required this.data, required this.code, this.faded = false, this.size = 190});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Opacity(
          opacity: faded ? 0.35 : 1,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: QrImageView(data: data, size: size, backgroundColor: Colors.white),
          ),
        ),
        const SizedBox(height: 12),
        SelectableText(code, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 5)),
      ],
    );
  }
}

/// Shows a pickup pass: its QR, details, sharing with the collector, and
/// revoking it (the parent or the admin). Returns true when it was revoked.
Future<bool> showPickupPassSheet(BuildContext context, PickupPass pass, {bool canRevoke = false}) async {
  final revoked = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _PickupPassSheet(pass: pass, canRevoke: canRevoke),
  );
  return revoked ?? false;
}

class _PickupPassSheet extends StatefulWidget {
  final PickupPass pass;
  final bool canRevoke;

  const _PickupPassSheet({required this.pass, required this.canRevoke});

  @override
  State<_PickupPassSheet> createState() => _PickupPassSheetState();
}

class _PickupPassSheetState extends State<_PickupPassSheet> {
  bool _busy = false;

  Future<void> _share() async {
    final school = AccountService.instance.activeMembership?.organization.name ?? 'the school';
    await SharePlus.instance.share(ShareParams(text: widget.pass.shareText(schoolName: school), subject: 'Pickup pass for ${widget.pass.studentName}'));
  }

  Future<void> _revoke() async {
    final pass = widget.pass;
    final sure = await confirmAction(
      context,
      title: 'Revoke Pickup Pass',
      message: '${pass.collectorName} will no longer be able to collect ${pass.studentName} with this pass.',
      confirmLabel: 'Revoke',
    );
    if (!sure || !mounted) return;
    setState(() => _busy = true);
    try {
      await SchoolApi.instance.revokePickupPass(pass.id);
      if (!mounted) return;
      showSuccessSnack(context, 'The pickup pass was revoked.');
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pass = widget.pass;
    final usable = pass.status == 'active';
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(child: Text('Pickup Pass', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                Pill(pass.statusLabel, pass.statusColor),
              ],
            ),
            const SizedBox(height: 16),
            Center(child: CodeQr(data: pass.qrData, code: pass.code, faded: !usable)),
            const SizedBox(height: 16),
            DetailsBox(rows: {
              'Child': '${pass.studentName} (${pass.className})',
              'Collector': '${pass.collectorName} • ${pass.relationshipLabel}',
              'Phone': pass.collectorPhone,
              'Valid': pass.windowText,
              if (pass.notes != null && pass.notes!.isNotEmpty) 'Notes': pass.notes!,
              if (pass.parentName != null) 'Issued by': pass.parentName!,
              if (pass.usedAt != null) 'Collected': formatMoment(pass.usedAt!),
              if (pass.releasedByName != null) 'Released by': pass.releasedByName!,
            }),
            const SizedBox(height: 16),
            if (usable)
              ElevatedButton.icon(
                onPressed: _share,
                icon: const Icon(Icons.share_rounded, size: 18),
                label: const Text('Share with Collector'),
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
                onPressed: _busy ? null : _revoke,
                icon: const Icon(Icons.block_rounded, color: AppColors.error),
                label: const Text('Revoke Pass', style: TextStyle(color: AppColors.error)),
                style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.error), minimumSize: const Size.fromHeight(46)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A grey box of "label: value" rows.
class DetailsBox extends StatelessWidget {
  final Map<String, String> rows;

  const DetailsBox({super.key, required this.rows});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (final row in rows.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 92, child: Text(row.key, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary))),
                  Expanded(child: Text(row.value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
