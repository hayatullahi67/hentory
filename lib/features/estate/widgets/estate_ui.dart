import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../data/estate_models.dart';

export '../../../core/widgets/list_ui.dart';

/// The coloured status pill of a visitor code.
class PassStatusBadge extends StatelessWidget {
  final PassStatus status;

  const PassStatusBadge(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: status.color.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(20)),
      child: Text(status.label, style: TextStyle(color: status.color, fontSize: 11, fontWeight: FontWeight.bold)),
    );
  }
}

/// One visitor code in a list.
class PassTile extends StatelessWidget {
  final VisitorPass pass;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool showHouse;

  const PassTile({super.key, required this.pass, this.onTap, this.trailing, this.showHouse = false});

  @override
  Widget build(BuildContext context) {
    final inside = pass.status == PassStatus.checkedIn;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(10)),
          child: Icon(
            inside ? Icons.check_circle_outline_rounded : Icons.qr_code_2_rounded,
            color: pass.status.color,
            size: 22,
          ),
        ),
        title: Text(pass.visitorName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(
          [
            '${pass.code} • ${pass.purpose.label}',
            if (showHouse) pass.house.label,
            pass.windowText,
          ].join('\n'),
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.35),
        ),
        isThreeLine: showHouse,
        trailing: trailing ?? PassStatusBadge(pass.status),
      ),
    );
  }
}

/// One line of the gate log: what happened, to whom, who issued the code
/// and which officer handled it.
class GateLogTile extends StatelessWidget {
  final GateLogEntry log;

  const GateLogTile({super.key, required this.log});

  @override
  Widget build(BuildContext context) {
    final color = log.isDenied ? AppColors.error : (log.isExit ? AppColors.textSecondary : AppColors.success);
    final icon = log.isDenied ? Icons.block_rounded : (log.isExit ? Icons.logout_rounded : Icons.login_rounded);
    final title = log.isDenied
        ? '${log.isExit ? 'Exit refused' : 'Refused'}: ${log.visitorName ?? 'Code ${log.code}'}'
        : '${log.isExit ? 'Left' : 'Entered'}: ${log.visitorName ?? log.code}';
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
                    Expanded(
                      child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: AppColors.textPrimary)),
                    ),
                    Text(formatMoment(log.time), style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  ],
                ),
                const SizedBox(height: 4),
                if (log.houseLabel != null) _line(Icons.home_outlined, log.houseLabel!),
                if (log.createdByName != null)
                  _line(Icons.person_add_alt_1_outlined, 'Code by ${log.createdByName} (${log.createdByRoleLabel})'),
                _line(Icons.shield_outlined, '${log.isDenied ? 'Refused' : 'Approved'} by ${log.officerName}'),
                if (log.reasonText != null)
                  _line(Icons.info_outline_rounded, log.reasonText!, color: log.isDenied ? AppColors.error : AppColors.textSecondary),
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
