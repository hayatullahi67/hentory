import 'dart:async';

import 'package:flutter/material.dart';
import '../api/api.dart';
import '../models/account_models.dart';
import '../theme/app_colors.dart';

/// A bottom sheet that loads a list from the backend and lets the user pick
/// one item. With [searchable], a search box filters the list on the server.
Future<PickItem?> showPickerSheet(
  BuildContext context, {
  required String title,
  required Future<List<PickItem>> Function(String search) load,
  bool searchable = false,
  String emptyMessage = 'Nothing to choose from yet.',
}) {
  return showModalBottomSheet<PickItem>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _PickerSheet(title: title, load: load, searchable: searchable, emptyMessage: emptyMessage),
  );
}

class _PickerSheet extends StatefulWidget {
  final String title;
  final Future<List<PickItem>> Function(String search) load;
  final bool searchable;
  final String emptyMessage;

  const _PickerSheet({required this.title, required this.load, required this.searchable, required this.emptyMessage});

  @override
  State<_PickerSheet> createState() => _PickerSheetState();
}

class _PickerSheetState extends State<_PickerSheet> {
  late Future<List<PickItem>> _items;
  String _search = '';
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _items = widget.load('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted || value.trim() == _search) return;
      setState(() {
        _search = value.trim();
        _items = widget.load(_search);
      });
    });
  }

  void _retry() => setState(() => _items = widget.load(_search));

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.75),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Text(
                widget.title,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                textAlign: TextAlign.center,
              ),
            ),
            if (widget.searchable)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: TextField(
                  autofocus: false,
                  onChanged: _onSearchChanged,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: const InputDecoration(
                    hintText: 'Search by name',
                    prefixIcon: Icon(Icons.search_rounded, color: AppColors.textSecondary),
                  ),
                ),
              ),
            const Divider(color: AppColors.border, height: 1),
            Flexible(
              child: FutureBuilder<List<PickItem>>(
                future: _items,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator(color: AppColors.brandRed)),
                    );
                  }
                  if (snapshot.hasError) {
                    final error = snapshot.error;
                    return _Message(
                      text: error is ApiException ? error.message : 'Could not load the list.',
                      actionLabel: 'Try again',
                      onAction: _retry,
                    );
                  }
                  final items = snapshot.data ?? const [];
                  if (items.isEmpty) {
                    return _Message(text: _search.isEmpty ? widget.emptyMessage : 'Nothing matches "$_search".');
                  }
                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const BouncingScrollPhysics(),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const Divider(color: AppColors.border, height: 1, indent: 16),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return ListTile(
                        title: Text(item.label, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                        subtitle: item.subtitle == null
                            ? null
                            : Text(item.subtitle!, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                        onTap: () => Navigator.pop(context, item),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _Message({required this.text, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text, style: const TextStyle(color: AppColors.textSecondary), textAlign: TextAlign.center),
          if (actionLabel != null) ...[
            const SizedBox(height: 12),
            TextButton(
              onPressed: onAction,
              child: Text(actionLabel!, style: const TextStyle(color: AppColors.brandRed, fontWeight: FontWeight.bold)),
            ),
          ],
        ],
      ),
    );
  }
}
