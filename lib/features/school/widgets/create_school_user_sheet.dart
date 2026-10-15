import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/auth_flow.dart';
import '../../auth/forgot_password_screen.dart';
import '../data/school_api.dart';
import '../data/school_models.dart';

/// The school admin creates a teacher, parent or security officer with a
/// starting password. They are active at once and must choose their own
/// password at first sign-in; nobody else ever sees it.
/// Returns true when a user was created.
Future<bool> showCreateSchoolUserSheet(BuildContext context, {String role = 'teacher'}) async {
  final created = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _CreateSchoolUserSheet(role: role),
  );
  return created ?? false;
}

class _CreateSchoolUserSheet extends StatefulWidget {
  final String role;

  const _CreateSchoolUserSheet({required this.role});

  @override
  State<_CreateSchoolUserSheet> createState() => _CreateSchoolUserSheetState();
}

class _CreateSchoolUserSheetState extends State<_CreateSchoolUserSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _gateController = TextEditingController();
  final _shiftController = TextEditingController();
  late String _role = widget.role;
  int? _classId;
  List<SchoolClassInfo>? _classes;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    SchoolApi.instance.classes().then((classes) {
      if (mounted) setState(() => _classes = classes);
    }).catchError((Object error) {
      if (mounted) showErrorSnack(context, error);
    });
  }

  @override
  void dispose() {
    for (final c in [_nameController, _emailController, _phoneController, _passwordController, _gateController, _shiftController]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final phone = _phoneController.text.trim();
    try {
      await SchoolApi.instance.createUser({
        'fullName': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        if (phone.isNotEmpty) 'phone': phone,
        'password': _passwordController.text,
        'role': _role,
        if (_role == 'teacher') 'classId': _classId,
        if (_role == 'school_security' && _gateController.text.trim().isNotEmpty) 'assignedGate': _gateController.text.trim(),
        if (_role == 'school_security' && _shiftController.text.trim().isNotEmpty) 'shift': _shiftController.text.trim(),
      });
      if (!mounted) return;
      showSuccessSnack(context, '${_nameController.text.trim()} can now sign in. Give them the starting password; they will choose their own.');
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
              const Text('Create a User', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text(
                'They are active straight away and must choose their own password the first time they sign in.',
                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'teacher', label: Text('Teacher')),
                  ButtonSegment(value: 'parent', label: Text('Parent')),
                  ButtonSegment(value: 'school_security', label: Text('Security')),
                ],
                selected: {_role},
                onSelectionChanged: (value) => setState(() => _role = value.first),
              ),
              const SizedBox(height: 16),
              AppTextField(
                labelText: 'Full Name',
                controller: _nameController,
                prefixIcon: Icons.person_outline_rounded,
                validator: (v) => (v ?? '').trim().length < 2 ? 'Enter their full name' : null,
              ),
              const SizedBox(height: 12),
              AppTextField(
                labelText: 'Email Address',
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                prefixIcon: Icons.alternate_email_rounded,
                validator: (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((v ?? '').trim()) ? null : 'Enter a valid email',
              ),
              const SizedBox(height: 12),
              AppTextField(labelText: 'Phone (optional)', controller: _phoneController, keyboardType: TextInputType.phone, prefixIcon: Icons.phone_android_rounded),
              const SizedBox(height: 12),
              AppTextField(
                labelText: 'Starting Password',
                hintText: 'At least 8 characters',
                controller: _passwordController,
                isPassword: true,
                prefixIcon: Icons.key_rounded,
                validator: validateNewPassword,
              ),
              const SizedBox(height: 12),
              if (_role == 'teacher')
                classes == null
                    ? const Center(child: CircularProgressIndicator(color: AppColors.brandRed))
                    : DropdownButtonFormField<int>(
                        initialValue: _classId,
                        isExpanded: true,
                        dropdownColor: AppColors.surface,
                        decoration: const InputDecoration(labelText: 'Class', prefixIcon: Icon(Icons.class_rounded, size: 20)),
                        items: classes.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
                        onChanged: (value) => setState(() => _classId = value),
                        validator: (value) => value == null ? 'Select the class' : null,
                      ),
              if (_role == 'school_security') ...[
                AppTextField(labelText: 'Gate (optional)', hintText: 'e.g. Main Gate', controller: _gateController, prefixIcon: Icons.door_front_door_outlined),
                const SizedBox(height: 12),
                AppTextField(labelText: 'Shift (optional)', hintText: 'e.g. 6:30am – 3pm', controller: _shiftController, prefixIcon: Icons.schedule_rounded),
              ],
              const SizedBox(height: 20),
              AppButton(text: 'Create User', isLoading: _saving, onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}
