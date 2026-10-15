import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/auth_flow.dart';
import '../data/event_api.dart';
import '../data/event_models.dart';

/// Invite a guest to an event, or edit an invitation ([invitation]).
/// After creating, the new invitation is returned through [onCreated] so its
/// QR can be shown and shared. Returns true when something was saved.
Future<bool> showInvitationFormSheet(
  BuildContext context, {
  required int eventId,
  Invitation? invitation,
  ValueChanged<Invitation>? onCreated,
}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _InvitationForm(eventId: eventId, invitation: invitation, onCreated: onCreated),
  );
  return saved ?? false;
}

class _InvitationForm extends StatefulWidget {
  final int eventId;
  final Invitation? invitation;
  final ValueChanged<Invitation>? onCreated;

  const _InvitationForm({required this.eventId, this.invitation, this.onCreated});

  @override
  State<_InvitationForm> createState() => _InvitationFormState();
}

class _InvitationFormState extends State<_InvitationForm> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(text: widget.invitation?.guestName ?? '');
  late final _phoneController = TextEditingController(text: widget.invitation?.phone ?? '');
  late final _emailController = TextEditingController(text: widget.invitation?.email ?? '');
  late final _tableController = TextEditingController(text: widget.invitation?.tableAssignment ?? '');
  late final _notesController = TextEditingController(text: widget.invitation?.notes ?? '');
  late String _category = widget.invitation?.category ?? 'regular';
  late int _extra = widget.invitation?.guestsAllowed ?? 0;
  bool _saving = false;

  bool get _editing => widget.invitation != null;

  @override
  void dispose() {
    for (final c in [_nameController, _phoneController, _emailController, _tableController, _notesController]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _text(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      if (_editing) {
        final before = widget.invitation!;
        final changes = <String, dynamic>{
          if (_nameController.text.trim() != before.guestName) 'guestName': _nameController.text.trim(),
          if (_text(_phoneController) != before.phone) 'phone': _text(_phoneController),
          if (_text(_emailController) != before.email) 'email': _text(_emailController),
          if (_text(_tableController) != before.tableAssignment) 'tableAssignment': _text(_tableController),
          if (_text(_notesController) != before.notes) 'notes': _text(_notesController),
          if (_category != before.category) 'category': _category,
          if (_extra != before.guestsAllowed) 'guestsAllowed': _extra,
        };
        if (changes.isNotEmpty) await EventApi.instance.updateInvitation(before.id, changes);
        if (!mounted) return;
        showSuccessSnack(context, 'Invitation updated.');
        Navigator.pop(context, true);
      } else {
        final created = await EventApi.instance.createInvitation(widget.eventId, {
          'guestName': _nameController.text.trim(),
          'phone': ?_text(_phoneController),
          'email': ?_text(_emailController),
          'guestsAllowed': _extra,
          'tableAssignment': ?_text(_tableController),
          'category': _category,
          'notes': ?_text(_notesController),
        });
        if (!mounted) return;
        Navigator.pop(context, true);
        widget.onCreated?.call(created);
      }
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(_editing ? 'Edit Invitation' : 'Invite a Guest', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              AppTextField(
                labelText: 'Guest Full Name',
                controller: _nameController,
                prefixIcon: Icons.person_outline_rounded,
                validator: (v) => (v ?? '').trim().length < 2 ? "Enter the guest's name" : null,
              ),
              const SizedBox(height: 12),
              AppTextField(
                labelText: 'Phone (optional)',
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                prefixIcon: Icons.phone_android_rounded,
                validator: (v) {
                  final phone = (v ?? '').replaceAll(RegExp(r'[\s\-().]'), '');
                  if (phone.isEmpty) return null;
                  return RegExp(r'^\+?[0-9]{7,15}$').hasMatch(phone) ? null : 'Enter a valid phone number';
                },
              ),
              const SizedBox(height: 12),
              AppTextField(
                labelText: 'Email (optional)',
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                prefixIcon: Icons.alternate_email_rounded,
                validator: (v) {
                  final email = (v ?? '').trim();
                  if (email.isEmpty) return null;
                  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email) ? null : 'Enter a valid email';
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _category,
                isExpanded: true,
                dropdownColor: AppColors.surface,
                decoration: const InputDecoration(labelText: 'Category', prefixIcon: Icon(Icons.workspace_premium_rounded, size: 20)),
                items: guestCategories.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
                onChanged: (value) => setState(() => _category = value ?? 'regular'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(
                    child: Text('Extra people the guest may bring', style: TextStyle(fontSize: 13.5)),
                  ),
                  IconButton(onPressed: _extra > 0 ? () => setState(() => _extra--) : null, icon: const Icon(Icons.remove_circle_outline_rounded)),
                  Text('$_extra', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  IconButton(onPressed: _extra < 50 ? () => setState(() => _extra++) : null, icon: const Icon(Icons.add_circle_outline_rounded)),
                ],
              ),
              const SizedBox(height: 4),
              AppTextField(labelText: 'Table (optional)', hintText: 'e.g. 12 or VIP-A', controller: _tableController, prefixIcon: Icons.table_restaurant_rounded),
              const SizedBox(height: 12),
              AppTextField(labelText: 'Notes for the door (optional)', controller: _notesController, prefixIcon: Icons.notes_rounded),
              const SizedBox(height: 20),
              AppButton(text: _editing ? 'Save Changes' : 'Create Invitation', isLoading: _saving, onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}
