import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../models/paged.dart';
import '../theme/app_colors.dart';
import 'period_log_view.dart';

/// One vertical bar in [StatsBarChartCard].
class BarDatum {
  final String label;
  final int value;
  final Color color;

  const BarDatum({required this.label, required this.value, required this.color});
}

/// Executive dark-themed vertical bar chart card with Y-axis ticks, dashed
/// horizontal gridlines, slim gradient bars, and a percentage legend strip.
class StatsBarChartCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<BarDatum> bars;
  final Widget? topContent;
  final bool loading;
  final Object? error;
  final VoidCallback? onRetry;

  const StatsBarChartCard({
    super.key,
    required this.title,
    this.subtitle,
    required this.bars,
    this.topContent,
    this.loading = false,
    this.error,
    this.onRetry,
  });

  /// Rounds [maxVal] up to a clean Y-axis ceiling (4, 8, 10, 20, 50, 100…).
  static int _niceCeiling(int maxVal) {
    if (maxVal <= 4) return 4;
    final magnitude = math.pow(10, (math.log(maxVal) / math.ln10).floor()).toInt();
    final normalized = maxVal / magnitude;
    final step = normalized <= 1.2
        ? 1.2
        : normalized <= 2
            ? 2
            : normalized <= 4
                ? 4
                : normalized <= 5
                    ? 5
                    : normalized <= 8
                        ? 8
                        : 10;
    return (step * magnitude).ceil();
  }

  @override
  Widget build(BuildContext context) {
    final maxVal = bars.fold<int>(0, (m, b) => b.value > m ? b.value : m);
    final total = bars.fold<int>(0, (sum, b) => sum + b.value);
    final ceiling = _niceCeiling(maxVal);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.brandRed.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.bar_chart_rounded, color: AppColors.brandRed, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                    ],
                  ],
                ),
              ),
              if (!loading && error == null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    '$total total',
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                ),
            ],
          ),
          if (topContent != null) ...[
            const SizedBox(height: 14),
            topContent!,
          ],
          const SizedBox(height: 18),
          if (loading)
            const SizedBox(
              height: 170,
              child: Center(child: CircularProgressIndicator(color: AppColors.brandRed, strokeWidth: 2.5)),
            )
          else if (error != null)
            SizedBox(
              height: 170,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_rounded, color: AppColors.textSecondary, size: 28),
                    const SizedBox(height: 8),
                    const Text('Could not load chart data.', style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                    if (onRetry != null)
                      TextButton(
                        onPressed: onRetry,
                        child: const Text('Retry', style: TextStyle(color: AppColors.brandRed, fontWeight: FontWeight.bold)),
                      ),
                  ],
                ),
              ),
            )
          else ...[
            _ChartPlotArea(bars: bars, ceiling: ceiling),
            const SizedBox(height: 14),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 12),
            Wrap(
              spacing: 14,
              runSpacing: 8,
              children: [
                for (final bar in bars) _LegendItem(bar: bar, total: total),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ChartPlotArea extends StatelessWidget {
  final List<BarDatum> bars;
  final int ceiling;

  const _ChartPlotArea({required this.bars, required this.ceiling});

  @override
  Widget build(BuildContext context) {
    const double plotHeight = 148;
    const double labelAreaHeight = 26;
    final midTick = (ceiling / 2).round();

    return SizedBox(
      height: plotHeight + labelAreaHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Y-axis tick labels.
          SizedBox(
            width: 30,
            child: Padding(
              padding: const EdgeInsets.only(bottom: labelAreaHeight),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('$ceiling', style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                  Text('$midTick', style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                  const Text('0', style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Gridlines + slim gradient bars.
          Expanded(
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 6,
                  bottom: labelAreaHeight,
                  child: CustomPaint(painter: _DashedGridPainter()),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final bar in bars)
                      Expanded(
                        child: _SlimBarColumn(
                          bar: bar,
                          ceiling: ceiling,
                          maxBarHeight: plotHeight - 30,
                          labelAreaHeight: labelAreaHeight,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SlimBarColumn extends StatelessWidget {
  final BarDatum bar;
  final int ceiling;
  final double maxBarHeight;
  final double labelAreaHeight;

  const _SlimBarColumn({
    required this.bar,
    required this.ceiling,
    required this.maxBarHeight,
    required this.labelAreaHeight,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = ceiling == 0 ? 0.0 : (bar.value / ceiling).clamp(0.0, 1.0);
    final targetHeight = bar.value == 0 ? 4.0 : (ratio * maxBarHeight).clamp(8.0, maxBarHeight);

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          '${bar.value}',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: bar.value == 0 ? AppColors.textSecondary : AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 5),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 4, end: targetHeight),
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeOutCubic,
          builder: (context, height, _) => Container(
            width: 30,
            height: height,
            decoration: BoxDecoration(
              gradient: bar.value == 0
                  ? null
                  : LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [bar.color, bar.color.withValues(alpha: 0.42)],
                    ),
              color: bar.value == 0 ? AppColors.surfaceElevated : null,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(8), bottom: Radius.circular(3)),
              boxShadow: bar.value == 0
                  ? null
                  : [
                      BoxShadow(
                        color: bar.color.withValues(alpha: 0.22),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
            ),
          ),
        ),
        SizedBox(
          height: labelAreaHeight,
          child: Center(
            child: Text(
              bar.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
            ),
          ),
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  final BarDatum bar;
  final int total;

  const _LegendItem({required this.bar, required this.total});

  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0 : ((bar.value * 100) / total).round();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: bar.color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          '${bar.label} ',
          style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
        ),
        Text(
          '${bar.value}',
          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
        ),
        Text(
          ' ($pct%)',
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _DashedGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.border.withValues(alpha: 0.7)
      ..strokeWidth = 1;

    for (final fraction in [0.0, 0.5, 1.0]) {
      final y = size.height * fraction;
      if (fraction == 1.0) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      } else {
        const dashWidth = 4.0;
        const dashSpace = 4.0;
        double x = 0;
        while (x < size.width) {
          canvas.drawLine(Offset(x, y), Offset(math.min(x + dashWidth, size.width), y), paint);
          x += dashWidth + dashSpace;
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Date-filtered bar chart card with a cohesive **Day / Week / Month / Year / Custom**
/// segmented pill bar built directly from paginated log endpoints.
class DatedActivityChartCard<T> extends StatefulWidget {
  final String title;
  final Object? reloadKey;
  final Future<Paged<T>> Function(int page) load;
  final DateTime Function(T item) timeOf;
  final List<BarDatum> Function(List<T> items) buildBars;

  const DatedActivityChartCard({
    super.key,
    required this.title,
    this.reloadKey,
    required this.load,
    required this.timeOf,
    required this.buildBars,
  });

  @override
  State<DatedActivityChartCard<T>> createState() => _DatedActivityChartCardState<T>();
}

class _DatedActivityChartCardState<T> extends State<DatedActivityChartCard<T>> {
  static const int _maxAutoPages = 8;

  LogPeriod _period = LogPeriod.day;
  DateTimeRange? _customRange;
  List<T> _items = const [];
  bool _loading = true;
  Object? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant DatedActivityChartCard<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reloadKey != widget.reloadKey) _load();
  }

  Future<void> _load() async {
    final id = ++_requestId;
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    final cutoffStart = _period.start(null, _customRange);
    final cutoffEnd = _period.endExclusive(_customRange);
    final collected = <T>[];

    try {
      for (var page = 1; page <= _maxAutoPages; page++) {
        final result = await widget.load(page);
        if (!mounted || id != _requestId) return;

        var hitOlder = false;
        for (final item in result.items) {
          final localTime = widget.timeOf(item).toLocal();
          if (localTime.isBefore(cutoffStart)) {
            hitOlder = true;
          } else if (cutoffEnd == null || localTime.isBefore(cutoffEnd)) {
            collected.add(item);
          }
        }
        if (hitOlder || !result.hasMore || result.items.isEmpty) break;
      }

      if (!mounted || id != _requestId) return;
      setState(() {
        _items = collected;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted || id != _requestId) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  Future<void> _selectPeriod(LogPeriod period) async {
    if (period == LogPeriod.custom) {
      final now = DateTime.now();
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(now.year - 5, 1, 1),
        lastDate: DateTime(now.year, now.month, now.day),
        initialDateRange: _customRange ??
            DateTimeRange(
              start: DateTime(now.year, now.month, now.day).subtract(const Duration(days: 6)),
              end: DateTime(now.year, now.month, now.day),
            ),
      );
      if (picked == null || !mounted) return;
      setState(() {
        _period = LogPeriod.custom;
        _customRange = picked;
      });
      await _load();
      return;
    }
    if (_period == period) return;
    setState(() => _period = period);
    await _load();
  }

  String get _periodLabel {
    if (_period != LogPeriod.custom || _customRange == null) return _period.description;
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    String fmt(DateTime d) => '${d.day} ${months[d.month - 1]}';
    final s = _customRange!.start;
    final e = _customRange!.end;
    return s.year == e.year && s.month == e.month && s.day == e.day ? fmt(s) : '${fmt(s)} – ${fmt(e)}';
  }

  @override
  Widget build(BuildContext context) {
    final bars = widget.buildBars(_items);
    return StatsBarChartCard(
      title: widget.title,
      subtitle: _periodLabel,
      bars: bars,
      loading: _loading,
      error: _error,
      onRetry: _load,
      topContent: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            for (final period in LogPeriod.values)
              Expanded(
                child: GestureDetector(
                  onTap: () => _selectPeriod(period),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    decoration: BoxDecoration(
                      color: _period == period ? AppColors.brandRed : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      period.label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: _period == period ? Colors.white : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
