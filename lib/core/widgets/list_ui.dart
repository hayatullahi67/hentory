import 'package:flutter/material.dart';
import '../api/api.dart';
import '../models/paged.dart';
import '../theme/app_colors.dart';

export '../models/paged.dart';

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

/// Covers the screen with a spinner while a check runs. Neither a tap nor
/// the phone's back button closes it; the caller closes it with
/// `Navigator.pop` once the answer is in.
void showWaiting(BuildContext context) {
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const PopScope(
      canPop: false,
      child: Center(child: CircularProgressIndicator(color: AppColors.brandRed)),
    ),
  );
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
