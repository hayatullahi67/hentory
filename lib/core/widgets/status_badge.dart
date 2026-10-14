import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../constants/enums.dart';

class StatusBadge extends StatelessWidget {
  final String statusText;
  final Color textColor;
  final Color backgroundColor;

  const StatusBadge({
    super.key,
    required this.statusText,
    required this.textColor,
    required this.backgroundColor,
  });

  /// Factory constructor to construct standard badges from [AccountStatus]
  factory StatusBadge.fromStatus(AccountStatus status, {Key? key}) {
    Color textColor;
    Color bgColor;
    String text = status.label;

    switch (status) {
      case AccountStatus.pending:
        textColor = AppColors.pending;
        bgColor = AppColors.pending.withValues(alpha: 0.12);
        break;
      case AccountStatus.approved:
      case AccountStatus.active:
        textColor = AppColors.success;
        bgColor = AppColors.success.withValues(alpha: 0.12);
        break;
      case AccountStatus.rejected:
      case AccountStatus.suspended:
      case AccountStatus.blocked:
        textColor = AppColors.error;
        bgColor = AppColors.error.withValues(alpha: 0.12);
        break;
    }

    return StatusBadge(
      key: key,
      statusText: text,
      textColor: textColor,
      backgroundColor: bgColor,
    );
  }

  /// Factory constructor for general verification results or other states
  factory StatusBadge.custom({
    required String text,
    required Color color,
    Key? key,
  }) {
    return StatusBadge(
      key: key,
      statusText: text,
      textColor: color,
      backgroundColor: color.withValues(alpha: 0.12),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        statusText.toUpperCase(),
        style: TextStyle(
          color: textColor,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
