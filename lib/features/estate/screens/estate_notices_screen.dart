import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/auth_flow.dart';
import '../data/estate_api.dart';
import '../data/estate_models.dart';
import '../widgets/estate_ui.dart';

/// Messages from the estate admin to everyone in the estate. The admin
/// ([canManage]) can post new ones and delete old ones; residents are
/// notified on their phones when one is posted.
class EstateNoticesScreen extends StatefulWidget {
  final bool canManage;

  const EstateNoticesScreen({super.key, this.canManage = false});

  @override
  State<EstateNoticesScreen> createState() => _EstateNoticesScreenState();
}

class _EstateNoticesScreenState extends State<EstateNoticesScreen> {
  int _version = 0;

  Future<void> _post() async {
    final posted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => const _NoticeForm(),
    );
    if (posted == true) setState(() => _version++);
  }

  Future<void> _delete(EstateNotice notice) async {
    final sure = await confirmAction(
      context,
      title: 'Delete Notice',
      message: '"${notice.title}" will be removed for everyone.',
      confirmLabel: 'Delete',
    );
    if (!sure) return;
    try {
      await EstateApi.instance.deleteNotice(notice.id);
      if (!mounted) return;
      showSuccessSnack(context, 'Notice deleted.');
      setState(() => _version++);
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Estate Notices')),
      floatingActionButton: widget.canManage
          ? FloatingActionButton.extended(
              onPressed: _post,
              backgroundColor: AppColors.brandRed,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.campaign_rounded),
              label: const Text('Post Notice'),
            )
          : null,
      body: PagedList<EstateNotice>(
        reloadKey: _version,
        load: (page) => EstateApi.instance.notices(page: page),
        empty: const EmptyState(
          icon: Icons.campaign_outlined,
          title: 'No notices yet',
          message: 'Announcements from the estate management will appear here.',
        ),
        itemBuilder: (context, notice) => Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.campaign_rounded, color: AppColors.brandRed, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(notice.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary)),
                  ),
                  if (widget.canManage)
                    IconButton(
                      tooltip: 'Delete',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                      onPressed: () => _delete(notice),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(notice.message, style: const TextStyle(fontSize: 13.5, color: AppColors.textPrimary, height: 1.45)),
              const SizedBox(height: 10),
              Text(
                '${notice.postedBy} • ${formatMoment(notice.createdAt)}',
                style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoticeForm extends StatefulWidget {
  const _NoticeForm();

  @override
  State<_NoticeForm> createState() => _NoticeFormState();
}

class _NoticeFormState extends State<_NoticeForm> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await EstateApi.instance.postNotice(title: _titleController.text, message: _messageController.text);
      if (!mounted) return;
      showSuccessSnack(context, 'Notice posted. Everyone in the estate is notified.');
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Post a Notice', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
            const SizedBox(height: 4),
            const Text(
              'Everyone in the estate sees it and gets a notification.',
              style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 18),
            AppTextField(
              labelText: 'Title',
              hintText: 'e.g. Water supply interruption',
              controller: _titleController,
              validator: (v) => (v ?? '').trim().length < 2 ? 'Enter a title' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _messageController,
              maxLines: 5,
              minLines: 3,
              maxLength: 2000,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: const InputDecoration(labelText: 'Message', alignLabelWithHint: true),
              validator: (v) => (v ?? '').trim().length < 2 ? 'Write the message' : null,
            ),
            const SizedBox(height: 12),
            AppButton(text: 'Post Notice', isLoading: _saving, onPressed: _submit),
          ],
        ),
      ),
    );
  }
}
