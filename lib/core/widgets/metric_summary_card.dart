import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Reusable, overflow-proof stats counter card for PassPoint dashboards.
/// Built without bulky icons to ensure a sleek, modern appearance and zero RenderFlex overflows.
class MetricSummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final String? subtext;
  final Color? valueColor;
  final String? trendText;
  final Color? trendColor;
  final VoidCallback? onTap;

  const MetricSummaryCard({
    super.key,
    required this.label,
    required this.value,
    this.subtext,
    this.valueColor,
    this.trendText,
    this.trendColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cardContent = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 12.0),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (trendText != null) ...[
                const SizedBox(width: 4),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: (trendColor ?? AppColors.brandRed).withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: (trendColor ?? AppColors.brandRed).withValues(alpha: 0.7),
                        width: 1.0,
                      ),
                    ),
                    child: Text(
                      trendText!,
                      style: TextStyle(
                        color: trendColor ?? AppColors.brandRed,
                        fontSize: 9.5,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                color: valueColor ?? AppColors.textPrimary,
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
          ),
          if (subtext != null) ...[
            const SizedBox(height: 3),
            Text(
              subtext!,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 10.5,
                fontWeight: FontWeight.w400,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );

    if (onTap != null) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: cardContent,
        ),
      );
    }

    return cardContent;
  }
}

/// Alias for MetricSummaryCard for seamless declarative usage
typedef StatsCard = MetricSummaryCard;
