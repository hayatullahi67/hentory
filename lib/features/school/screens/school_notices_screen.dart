import 'package:flutter/material.dart';
import '../../../core/services/account_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/auth_flow.dart';
import '../data/school_api.dart';
import '../data/school_models.dart';
import '../widgets/school_ui.dart';

/// Alerts and notices for the whole school. Teachers and the admin
/// ([canPost]) can send one; everyone at the school is notified. The admin
/// can delete any; a teacher only their own.
class SchoolNoticesScreen extends StatefulWidget {
  final bool canPost;
  final bool canDeleteAny;

  const SchoolNoticesScreen({super.key, this.canPost = false, this.canDeleteAny = false});

  @override
  State<SchoolNoticesScreen> createState() => _SchoolNoticesScreenState();
}

class _SchoolNoticesScreenState extends State<SchoolNoticesScreen> {
  int _version = 0;

  Future<void> _post() async {
    final posted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => const _AlertForm(),
    );
    if (posted == true) setState(() => _version++);
  }

  Future<void> _delete(SchoolNotice notice) async {
    final sure = await confirmAction(context, title: 'Delete Alert', message: '"${notice.title}" will be removed for everyone.', confirmLabel: 'Delete');
    if (!sure) return;
    try {
      await SchoolApi.instance.deleteNotice(notice.id);
      if (!mounted) return;
      showSuccessSnack(context, 'Alert deleted.');
      setState(() => _version++);
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final myName = AccountService.instance.user?.fullName;
    return Scaffold(
      appBar: AppBar(title: const Text('School Alerts')),
      floatingActionButton: widget.canPost
          ? FloatingActionButton.extended(
              onPressed: _post,
              backgroundColor: AppColors.brandRed,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.campaign_rounded),
              label: const Text('Send Alert'),
            )
          : null,
      body: PagedList<SchoolNotice>(
        reloadKey: _version,
        load: (page) => SchoolApi.instance.notices(page: page),
        empty: const EmptyState(icon: Icons.campaign_outlined, title: 'No alerts yet', message: 'Alerts and notices from the school appear here.'),
        itemBuilder: (context, notice) {
          final (icon, color) = notice.look;
          final canDelete = widget.canDeleteAny || (widget.canPost && notice.postedBy == myName);
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: notice.category == 'safety_alert' ? AppColors.error.withValues(alpha: 0.5) : AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, color: color, size: 20),
                    const SizedBox(width: 8),
                    Expanded(child: Text(notice.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15))),
                    if (canDelete)
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                        onPressed: () => _delete(notice),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(notice.message, style: const TextStyle(fontSize: 13.5, height: 1.45)),
                const SizedBox(height: 10),
                Text('${notice.postedBy} • ${formatMoment(notice.createdAt)}', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _AlertForm extends StatefulWidget {
  const _AlertForm();

  @override
  State<_AlertForm> createState() => _AlertFormState();
}

class _AlertFormState extends State<_AlertForm> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();
  String _category = 'general_info';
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
      await SchoolApi.instance.postNotice(category: _category, title: _titleController.text, message: _messageController.text);
      if (!mounted) return;
      showSuccessSnack(context, 'Alert sent. Everyone at the school is notified.');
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
            const Text('Send an Alert', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _category,
              isExpanded: true,
              dropdownColor: AppColors.surface,
              decoration: const InputDecoration(labelText: 'Kind of alert'),
              items: noticeCategories.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
              onChanged: (value) => setState(() => _category = value ?? 'general_info'),
            ),
            const SizedBox(height: 14),
            AppTextField(labelText: 'Title (optional)', hintText: noticeCategories[_category], controller: _titleController),
            const SizedBox(height: 14),
            TextFormField(
              controller: _messageController,
              minLines: 3,
              maxLines: 5,
              maxLength: 2000,
              decoration: const InputDecoration(labelText: 'Message', alignLabelWithHint: true),
              validator: (v) => (v ?? '').trim().length < 2 ? 'Write the message' : null,
            ),
            const SizedBox(height: 12),
            AppButton(text: 'Send Alert', isLoading: _saving, onPressed: _submit),
          ],
        ),
      ),
    );
  }
}
