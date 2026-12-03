import 'package:flutter/material.dart';
import '../models/paged.dart';
import '../theme/app_colors.dart';
import 'list_ui.dart';

/// Time period filter for Portal and Admin attendance/gate logs.
enum LogPeriod {
  day('Day', 'Today'),
  week('Week', 'This week'),
  month('Month', 'This month'),
  year('Year', 'This year'),
  custom('Custom', 'Custom range');

  final String label;
  final String description;
  const LogPeriod(this.label, this.description);

  /// Local start timestamp (inclusive) for this period relative to [now].
  DateTime start([DateTime? now, DateTimeRange? customRange]) {
    final t = (now ?? DateTime.now()).toLocal();
    final startOfToday = DateTime(t.year, t.month, t.day);
    return switch (this) {
      LogPeriod.day => startOfToday,
      LogPeriod.week => startOfToday.subtract(Duration(days: t.weekday - 1)),
      LogPeriod.month => DateTime(t.year, t.month, 1),
      LogPeriod.year => DateTime(t.year, 1, 1),
      LogPeriod.custom => customRange == null
          ? startOfToday
          : DateTime(customRange.start.year, customRange.start.month, customRange.start.day),
    };
  }

  /// Local end timestamp (exclusive) when using [LogPeriod.custom], or null for open-ended up to now.
  DateTime? endExclusive([DateTimeRange? customRange]) {
    if (this != LogPeriod.custom || customRange == null) return null;
    return DateTime(customRange.end.year, customRange.end.month, customRange.end.day + 1);
  }

  /// True when [time] falls inside this period relative to [now].
  bool includes(DateTime time, [DateTime? now, DateTimeRange? customRange]) {
    final local = time.toLocal();
    if (local.isBefore(start(now, customRange))) return false;
    final end = endExclusive(customRange);
    if (end != null && !local.isBefore(end)) return false;
    return true;
  }
}

/// A summary metric pill displayed in [PeriodLogView].
class PeriodStat {
  final String label;
  final int count;
  final Color color;

  const PeriodStat(this.label, this.count, this.color);
}

/// Attendance / gate log viewer with **Day, Week, Month, Year, and Custom range**
/// filtering, optional search bar, period summary counts, pull-to-refresh, and
/// automatic pagination.
class PeriodLogView<T> extends StatefulWidget {
  final Object? reloadKey;
  final Future<Paged<T>> Function(int page) load;
  final DateTime Function(T item) timeOf;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final List<PeriodStat> Function(List<T> items)? buildStats;
  final Widget? searchBar;
  final Widget? filterRow;
  final String emptyTitle;
  final String? emptyMessage;

  const PeriodLogView({
    super.key,
    this.reloadKey,
    required this.load,
    required this.timeOf,
    required this.itemBuilder,
    this.buildStats,
    this.searchBar,
    this.filterRow,
    this.emptyTitle = 'Nothing recorded',
    this.emptyMessage,
  });

  @override
  State<PeriodLogView<T>> createState() => _PeriodLogViewState<T>();
}

class _PeriodLogViewState<T> extends State<PeriodLogView<T>> {
  static const int _maxAutoPages = 10;

  LogPeriod _period = LogPeriod.day;
  DateTimeRange? _customRange;
  List<T> _items = const [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMoreInPeriod = false;
  int _nextPage = 1;
  Object? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void didUpdateWidget(covariant PeriodLogView<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reloadKey != widget.reloadKey) _reload();
  }

  Future<void> _reload() async {
    final id = ++_requestId;
    setState(() {
      _loading = true;
      _loadingMore = false;
      _error = null;
      _items = const [];
      _nextPage = 1;
      _hasMoreInPeriod = false;
    });
    await _fetchUntilCutoff(id, startPage: 1, existing: const []);
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMoreInPeriod) return;
    final id = ++_requestId;
    setState(() => _loadingMore = true);
    await _fetchUntilCutoff(id, startPage: _nextPage, existing: _items);
  }

  Future<void> _fetchUntilCutoff(int id, {required int startPage, required List<T> existing}) async {
    final cutoffStart = _period.start(null, _customRange);
    final cutoffEnd = _period.endExclusive(_customRange);
    final collected = List<T>.from(existing);
    var page = startPage;
    var pagesFetched = 0;
    var hasMore = false;

    try {
      while (pagesFetched < _maxAutoPages) {
        final result = await widget.load(page);
        if (!mounted || id != _requestId) return;
        pagesFetched++;

        var hitOlderThanPeriod = false;
        for (final item in result.items) {
          final localTime = widget.timeOf(item).toLocal();
          if (localTime.isBefore(cutoffStart)) {
            hitOlderThanPeriod = true;
          } else if (cutoffEnd == null || localTime.isBefore(cutoffEnd)) {
            collected.add(item);
          }
        }

        page++;
        if (hitOlderThanPeriod || !result.hasMore || result.items.isEmpty) {
          hasMore = false;
          break;
        }
        hasMore = true;
      }

      if (!mounted || id != _requestId) return;
      setState(() {
        _items = collected;
        _nextPage = page;
        _hasMoreInPeriod = hasMore;
        _loading = false;
        _loadingMore = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted || id != _requestId) return;
      setState(() {
        _error = error;
        _loading = false;
        _loadingMore = false;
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
      await _reload();
      return;
    }
    if (_period == period) return;
    setState(() => _period = period);
    await _reload();
  }

  String get _periodDescription {
    if (_period != LogPeriod.custom || _customRange == null) return _period.description;
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    String fmt(DateTime d) => '${d.day} ${months[d.month - 1]}';
    final s = _customRange!.start;
    final e = _customRange!.end;
    return s.year == e.year && s.month == e.month && s.day == e.day ? fmt(s) : '${fmt(s)} – ${fmt(e)}';
  }

  @override
  Widget build(BuildContext context) {
    final stats = widget.buildStats?.call(_items) ?? const <PeriodStat>[];

    return Column(
      children: [
        if (widget.searchBar != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: widget.searchBar!,
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(20, widget.searchBar != null ? 10 : 14, 20, 0),
          child: Row(
            children: [
              for (final period in LogPeriod.values)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: period == LogPeriod.custom ? 0 : 6),
                    child: _PeriodButton(
                      label: period.label,
                      selected: _period == period,
                      onTap: () => _selectPeriod(period),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (widget.filterRow != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: widget.filterRow!,
          ),
        if (!_loading && _error == null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '$_periodDescription • ${_items.length} record${_items.length == 1 ? '' : 's'}',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                    ),
                  ),
                  if (stats.isNotEmpty)
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final stat in stats)
                          Text(
                            '${stat.label}: ${stat.count}',
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: stat.color),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.brandRed,
            onRefresh: _reload,
            child: _buildBody(),
          ),
        ),
      ],
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 80),
          Center(child: CircularProgressIndicator(color: AppColors.brandRed)),
        ],
      );
    }
    if (_error != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [EmptyState.error(_error!, onRetry: _reload)],
      );
    }
    if (_items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          EmptyState(
            icon: Icons.receipt_long_outlined,
            title: widget.emptyTitle,
            message: widget.emptyMessage ?? 'No records for ${_periodDescription.toLowerCase()}.',
          ),
        ],
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      itemCount: _items.length + (_hasMoreInPeriod ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= _items.length) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child: _loadingMore
                  ? const CircularProgressIndicator(color: AppColors.brandRed)
                  : OutlinedButton(
                      onPressed: _loadMore,
                      child: const Text('Load more'),
                    ),
            ),
          );
        }
        return widget.itemBuilder(context, _items[index]);
      },
    );
  }
}

class _PeriodButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PeriodButton({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.brandRed : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: selected ? AppColors.brandRed : AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
