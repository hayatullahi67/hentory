import 'package:flutter/material.dart';
import '../../../core/constants/enums.dart';
import '../../../core/models/account_models.dart';
import '../../../core/services/account_service.dart';
import '../../../core/services/directory_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/picker_sheet.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/auth_flow.dart';
import '../data/school_api.dart';
import '../data/school_models.dart';
import '../screens/school_classes_screen.dart';

/// Enrols a student. A parent's child waits for the school admin to approve;
/// a student the admin adds is enrolled at once (and can be linked to a
/// parent already registered at the school). Returns true when enrolled.
Future<bool> showEnrolStudentSheet(BuildContext context) async {
  final enrolled = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => const _EnrolStudentSheet(),
  );
  return enrolled ?? false;
}

class _EnrolStudentSheet extends StatefulWidget {
  const _EnrolStudentSheet();

  @override
  State<_EnrolStudentSheet> createState() => _EnrolStudentSheetState();
}

class _EnrolStudentSheetState extends State<_EnrolStudentSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  ReleaseMode _releaseMode = ReleaseMode.authorizedPickup;
  int? _classId;
  PickItem? _parent;
  List<PickItem>? _classes;
  bool _saving = false;

  bool get _isAdmin => AccountService.instance.activeMembership?.role == UserRole.schoolAdmin;

  @override
  void initState() {
    super.initState();
    _loadClasses();
  }

  Future<void> _loadClasses() async {
    final schoolId = AccountService.instance.activeMembership!.organization.id;
    try {
      final classes = await DirectoryService.instance.classes(schoolId);
      if (mounted) setState(() => _classes = classes);
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    }
  }

  Future<void> _openAddClasses() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const SchoolClassesScreen()));
    if (!mounted) return;
    setState(() => _classes = null);
    await _loadClasses();
  }

  /// Searches every approved parent at the school, not just the first page.
  Future<void> _pickParent() async {
    final picked = await showPickerSheet(
      context,
      title: 'Link a Parent',
      searchable: true,
      load: (search) async {
        final page = await SchoolApi.instance.members(role: 'parent', status: 'active', search: search.isEmpty ? null : search);
        return [for (final p in page.items) PickItem(id: p.id, label: p.fullName, subtitle: p.email)];
      },
      emptyMessage: 'No approved parents yet.',
    );
    if (picked != null) setState(() => _parent = picked);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_classId == null) {
      showErrorSnack(context, 'Please add and select a class first.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      final student = await SchoolApi.instance.enrol(
        fullName: _nameController.text,
        classId: _classId!,
        releaseMode: _releaseMode,
        parentMembershipId: _parent?.id,
      );
      if (!mounted) return;
      showSuccessSnack(
        context,
        student.isActive ? '${student.fullName} is enrolled.' : '${student.fullName} was sent to the school for approval.',
      );
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final classes = _classes;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_isAdmin ? 'Add a Student' : 'Enrol Your Student', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text(
                            _isAdmin ? 'The student is enrolled at once.' : 'The school confirms the enrolment before the student can use the gate.',
                            style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Commented out for now per client request (no need for student's name).
                // AppTextField(
                //   labelText: "Student's Full Name",
                //   controller: _nameController,
                //   prefixIcon: Icons.child_care_rounded,
                //   validator: (v) => (v ?? '').trim().length < 2 ? "Enter the student's full name" : null,
                // ),
                // const SizedBox(height: 14),
                if (classes == null)
                  const Center(child: CircularProgressIndicator(color: AppColors.brandRed))
                else if (classes.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.pending.withValues(alpha: 0.45)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'No classes added yet',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _isAdmin
                              ? 'Add your school\'s classes first so you can assign this student to a class.'
                              : 'The school has not added its classes yet.',
                          style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                        ),
                        if (_isAdmin) ...[
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _openAddClasses,
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Add Classes Now'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.brandRed,
                              side: const BorderSide(color: AppColors.brandRed),
                            ),
                          ),
                        ],
                      ],
                    ),
                  )
                else
                  DropdownButtonFormField<int>(
                    initialValue: _classId,
                    isExpanded: true,
                    dropdownColor: AppColors.surface,
                    decoration: const InputDecoration(labelText: 'Class', prefixIcon: Icon(Icons.class_rounded, size: 20)),
                    items: classes.map((c) => DropdownMenuItem(value: c.id, child: Text(c.label))).toList(),
                    onChanged: (value) => setState(() => _classId = value),
                    validator: (value) => value == null ? 'Select the class' : null,
                  ),
                const SizedBox(height: 14),
                DropdownButtonFormField<ReleaseMode>(
                  initialValue: _releaseMode,
                  isExpanded: true,
                  dropdownColor: AppColors.surface,
                  decoration: const InputDecoration(labelText: 'How the student leaves school', prefixIcon: Icon(Icons.directions_walk_rounded, size: 20)),
                  items: ReleaseMode.values.map((m) => DropdownMenuItem(value: m, child: Text(m.label))).toList(),
                  onChanged: (value) => setState(() => _releaseMode = value ?? ReleaseMode.authorizedPickup),
                ),
                const SizedBox(height: 6),
                Text(_releaseMode.help, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                if (_isAdmin) ...[
                  const SizedBox(height: 14),
                  Material(
                    color: AppColors.surfaceElevated,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.border)),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      onTap: _pickParent,
                      leading: const Icon(Icons.family_restroom_rounded, size: 20, color: AppColors.textSecondary),
                      title: Text(_parent?.label ?? 'Parent (optional)', style: const TextStyle(fontSize: 14)),
                      subtitle: Text(_parent?.subtitle ?? 'Tap to search the school\'s parents', style: const TextStyle(fontSize: 12)),
                      trailing: _parent == null
                          ? const Icon(Icons.search_rounded)
                          : IconButton(
                              tooltip: 'No parent',
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () => setState(() => _parent = null),
                            ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                AppButton(text: _isAdmin ? 'Add Student' : 'Send for Approval', isLoading: _saving, onPressed: _submit),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
