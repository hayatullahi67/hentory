import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/auth_flow.dart';
import '../../estate/widgets/pass_validity_fields.dart';
import '../data/school_api.dart';
import '../data/school_models.dart';
import '../widgets/school_ui.dart';

/// A parent authorises someone (an uncle, a driver...) to collect their child
/// once, inside a time window. The collector shows the code or QR at the
/// school gate. Returns true when a pass was created.
class CreatePickupPassScreen extends StatefulWidget {
  final int? initialStudentId;

  const CreatePickupPassScreen({super.key, this.initialStudentId});

  @override
  State<CreatePickupPassScreen> createState() => _CreatePickupPassScreenState();
}

class _CreatePickupPassScreenState extends State<CreatePickupPassScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _notesController = TextEditingController();
  String? _relationship;
  int? _studentId;
  PassValidity _validity = PassValidity.defaultFor(DateTime.now());
  List<Student>? _children;
  Object? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _studentId = widget.initialStudentId;
    _loadChildren();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadChildren() async {
    try {
      final page = await SchoolApi.instance.students(status: 'active');
      if (!mounted) return;
      setState(() {
        _children = page.items;
        _error = null;
        if (_studentId == null && page.items.length == 1) _studentId = page.items.first.id;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final problem = _validity.validate(DateTime.now());
    if (problem != null) {
      showErrorSnack(context, problem);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      final pass = await SchoolApi.instance.createPickupPass(
        studentId: _studentId!,
        collectorName: _nameController.text,
        collectorPhone: _phoneController.text,
        relationship: _relationship!,
        notes: _notesController.text,
        validFrom: _validity.validFrom,
        validTo: _validity.validTo,
      );
      if (!mounted) return;
      showSuccessSnack(context, 'Pickup pass created. Share it with ${pass.collectorName}.');
      await showPickupPassSheet(context, pass, canRevoke: true);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final children = _children;
    return Scaffold(
      appBar: AppBar(title: const Text('Authorise a Pickup')),
      body: SafeArea(
        child: children == null
            ? Center(
                child: _error == null
                    ? const CircularProgressIndicator(color: AppColors.brandRed)
                    : Padding(padding: const EdgeInsets.all(20), child: EmptyState.error(_error!, onRetry: _loadChildren)),
              )
            : children.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(20),
                    child: EmptyState(
                      icon: Icons.child_care_rounded,
                      title: 'No enrolled students yet',
                      message: 'Pickup passes can be made once the school has approved your student.',
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'The person you authorise shows the code at the school gate. It works once, only within the time you set.',
                            style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
                          ),
                          const SizedBox(height: 18),
                          DropdownButtonFormField<int>(
                            initialValue: _studentId,
                            isExpanded: true,
                            dropdownColor: AppColors.surface,
                            decoration: const InputDecoration(labelText: 'Student', prefixIcon: Icon(Icons.child_care_rounded, size: 20)),
                            items: children
                                .map((c) => DropdownMenuItem(value: c.id, child: Text('${c.fullName} (${c.className})')))
                                .toList(),
                            onChanged: (value) => setState(() => _studentId = value),
                            validator: (value) => value == null ? 'Select the student' : null,
                          ),
                          const SizedBox(height: 14),
                          AppTextField(
                            labelText: "Collector's Full Name",
                            hintText: 'e.g. Tunde Bakare',
                            controller: _nameController,
                            prefixIcon: Icons.person_outline_rounded,
                            validator: (v) => (v ?? '').trim().length < 2 ? "Enter the collector's name" : null,
                          ),
                          const SizedBox(height: 14),
                          AppTextField(
                            labelText: "Collector's Phone",
                            hintText: 'e.g. +234 803 123 4567',
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            prefixIcon: Icons.phone_android_rounded,
                            validator: (v) {
                              final phone = (v ?? '').replaceAll(RegExp(r'[\s\-().]'), '');
                              return RegExp(r'^\+?[0-9]{7,15}$').hasMatch(phone) ? null : 'Enter a valid phone number';
                            },
                          ),
                          const SizedBox(height: 14),
                          DropdownButtonFormField<String>(
                            initialValue: _relationship,
                            isExpanded: true,
                            dropdownColor: AppColors.surface,
                            decoration: const InputDecoration(labelText: 'Relationship', prefixIcon: Icon(Icons.family_restroom_rounded, size: 20)),
                            items: pickupRelationships.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
                            onChanged: (value) => setState(() => _relationship = value),
                            validator: (value) => value == null ? 'Select the relationship' : null,
                          ),
                          const SizedBox(height: 14),
                          PassValidityFields(
                            initialValue: _validity,
                            dateLabel: 'Pickup Date',
                            onChanged: (value) => _validity = value,
                          ),
                          const SizedBox(height: 14),
                          AppTextField(
                            labelText: 'Notes for portal (optional)',
                            hintText: 'e.g. Will come in a red car',
                            controller: _notesController,
                            prefixIcon: Icons.notes_rounded,
                          ),
                          const SizedBox(height: 24),
                          AppButton(text: 'Create Pickup Pass', icon: Icons.qr_code_rounded, isLoading: _saving, onPressed: _submit),
                        ],
                      ),
                    ),
                  ),
      ),
    );
  }
}
