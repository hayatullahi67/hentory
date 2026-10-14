import 'package:flutter/material.dart';
import '../../../core/api/api.dart';
import '../../../core/theme/app_colors.dart';
import '../data/estate_models.dart';

/// Small grey capital heading above a section.
class SectionLabel extends StatelessWidget {
  final String text;
  final Widget? trailing;

  const SectionLabel(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary, letterSpacing: 0.8),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// A friendly "nothing here" or "could not load" box.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyState({super.key, required this.icon, required this.title, this.message, this.actionLabel, this.onAction});

  /// For a failed load: the error's message and a retry button.
  factory EmptyState.error(Object error, {required VoidCallback onRetry}) => EmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'Could not load this',
        message: error is ApiException ? error.message : 'Please check your connection and try again.',
        actionLabel: 'Try again',
        onAction: onRetry,
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.textMuted.withValues(alpha: 0.7), size: 36),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
          if (message != null) ...[
            const SizedBox(height: 4),
            Text(message!, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5), textAlign: TextAlign.center),
          ],
          if (actionLabel != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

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
        ? 'Refused: ${log.visitorName ?? 'Code ${log.code}'}'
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

/// A list that loads page by page from the backend, with pull to refresh,
/// loading, empty and error states. Change [reloadKey] to start again (for
/// example when a filter changes).
class PagedList<T> extends StatefulWidget {
  final Future<Paged<T>> Function(int page) load;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final Widget empty;
  final Object? reloadKey;
  final Widget? header;
  final EdgeInsets padding;

  const PagedList({
    super.key,
    required this.load,
    required this.itemBuilder,
    required this.empty,
    this.reloadKey,
    this.header,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 24),
  });

  @override
  State<PagedList<T>> createState() => PagedListState<T>();
}

class PagedListState<T> extends State<PagedList<T>> {
  final List<T> _items = [];
  int _page = 0;
  bool _hasMore = true;
  bool _loading = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void didUpdateWidget(covariant PagedList<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reloadKey != widget.reloadKey) reload();
  }

  /// Each reload starts a new generation; answers to older requests are ignored.
  int _generation = 0;

  /// Starts again from the first page.
  Future<void> reload() async {
    _generation++;
    setState(() {
      _items.clear();
      _page = 0;
      _hasMore = true;
      _error = null;
      _loading = false;
    });
    await _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loading || !_hasMore) return;
    final generation = _generation;
    setState(() => _loading = true);
    try {
      final result = await widget.load(_page + 1);
      if (!mounted || generation != _generation) return;
      setState(() {
        _items.addAll(result.items);
        _page = result.page;
        _hasMore = result.hasMore && result.items.isNotEmpty;
      });
    } catch (error) {
      if (mounted && generation == _generation) setState(() => _error = error);
    } finally {
      if (mounted && generation == _generation) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[?widget.header];
    if (_items.isEmpty && _loading) {
      children.add(const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator(color: AppColors.brandRed)),
      ));
    } else if (_items.isEmpty && _error != null) {
      children.add(EmptyState.error(_error!, onRetry: reload));
    } else if (_items.isEmpty) {
      children.add(widget.empty);
    } else {
      children.addAll(_items.map((item) => widget.itemBuilder(context, item)));
      if (_hasMore) {
        children.add(Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Center(
            child: _loading
                ? const CircularProgressIndicator(color: AppColors.brandRed, strokeWidth: 2)
                : TextButton(onPressed: _loadMore, child: const Text('Load more', style: TextStyle(color: AppColors.brandRed))),
          ),
        ));
      }
    }
    return RefreshIndicator(
      color: AppColors.brandRed,
      onRefresh: reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: widget.padding,
        children: children,
      ),
    );
  }
}

/// A row of choice chips used to filter a list.
class FilterChips extends StatelessWidget {
  final List<String> labels;
  final String selected;
  final ValueChanged<String> onSelected;

  const FilterChips({super.key, required this.labels, required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: labels.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final label = labels[index];
          final isSelected = label == selected;
          return ChoiceChip(
            label: Text(label),
            selected: isSelected,
            onSelected: (_) => onSelected(label),
            selectedColor: AppColors.brandRed,
            labelStyle: TextStyle(color: isSelected ? Colors.white : AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 12.5),
            backgroundColor: AppColors.surface,
            side: BorderSide(color: isSelected ? AppColors.brandRed : AppColors.border),
            showCheckmark: false,
          );
        },
      ),
    );
  }
}

/// Asks "are you sure?" and returns true when confirmed.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = true,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: destructive ? AppColors.error : AppColors.brandRed,
            minimumSize: const Size(80, 36),
          ),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
