import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/auth_flow.dart';
import '../../auth/forgot_password_screen.dart';
import '../data/estate_api.dart';
import '../data/estate_models.dart';

/// The estate admin creates a resident or a security officer with a
/// starting password. The account is active at once; at first sign-in the
/// person must choose their own password, which nobody else ever sees.
/// Returns true when a user was created.
Future<bool> showCreateEstateUserSheet(BuildContext context, {bool security = false}) async {
  final created = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _CreateEstateUserSheet(security: security),
  );
  return created ?? false;
}

class _CreateEstateUserSheet extends StatefulWidget {
  final bool security;

  const _CreateEstateUserSheet({required this.security});

  @override
  State<_CreateEstateUserSheet> createState() => _CreateEstateUserSheetState();
}

class _CreateEstateUserSheetState extends State<_CreateEstateUserSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _gateController = TextEditingController();
  final _shiftController = TextEditingController();
  late bool _security = widget.security;
  List<EstateStreet>? _streets;
  EstateStreet? _street;
  EstateHouse? _house;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    EstateApi.instance.streets().then((streets) {
      if (mounted) setState(() => _streets = streets);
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
      await EstateApi.instance.createUser({
        'fullName': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        if (phone.isNotEmpty) 'phone': phone,
        'password': _passwordController.text,
        'role': _security ? 'estate_security' : 'resident',
        if (_security && _gateController.text.trim().isNotEmpty) 'assignedGate': _gateController.text.trim(),
        if (_security && _shiftController.text.trim().isNotEmpty) 'shift': _shiftController.text.trim(),
        if (!_security) 'streetId': _street!.id,
        if (!_security) 'houseId': _house!.id,
      });
      if (!mounted) return;
      showSuccessSnack(
        context,
        '${_nameController.text.trim()} can now sign in. Give them the starting password; they will choose their own.',
      );
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _dropdown<T>({
    required String label,
    required T? value,
    required List<T> items,
    required String Function(T) text,
    required ValueChanged<T?> onChanged,
    required String requiredMessage,
  }) {
    return DropdownButtonFormField<T>(
      key: ValueKey('$label-$value-${items.length}'),
      initialValue: value,
      isExpanded: true,
      dropdownColor: AppColors.surface,
      decoration: InputDecoration(labelText: label),
      items: items.map((item) => DropdownMenuItem(value: item, child: Text(text(item), style: const TextStyle(color: AppColors.textPrimary)))).toList(),
      onChanged: onChanged,
      validator: (v) => v == null ? requiredMessage : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final streets = _streets;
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
              const Text('Create a User', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
              const SizedBox(height: 4),
              const Text(
                'They are active straight away and must choose their own password the first time they sign in.',
                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Resident'), icon: Icon(Icons.home_rounded)),
                  ButtonSegment(value: true, label: Text('Security'), icon: Icon(Icons.shield_rounded)),
                ],
                selected: {_security},
                onSelectionChanged: (value) => setState(() => _security = value.first),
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
              AppTextField(
                labelText: 'Phone (optional)',
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                prefixIcon: Icons.phone_android_rounded,
              ),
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
              if (!_security) ...[
                if (streets == null)
                  const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator(color: AppColors.brandRed)))
                else if (streets.isEmpty)
                  const Text('Add streets and houses in Settings first.', style: TextStyle(color: AppColors.error))
                else
                  Row(
                    children: [
                      Expanded(
                        child: _dropdown<EstateStreet>(
                          label: 'Street',
                          value: _street,
                          items: streets,
                          text: (s) => s.name,
                          onChanged: (s) => setState(() {
                            _street = s;
                            _house = null;
                          }),
                          requiredMessage: 'Select the street',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _dropdown<EstateHouse>(
                          label: 'House',
                          value: _house,
                          items: _street?.houses ?? const [],
                          text: (h) => h.number,
                          onChanged: (h) => setState(() => _house = h),
                          requiredMessage: 'Select the house',
                        ),
                      ),
                    ],
                  ),
              ] else ...[
                AppTextField(labelText: 'Gate (optional)', hintText: 'e.g. Main Gate', controller: _gateController, prefixIcon: Icons.door_front_door_outlined),
                const SizedBox(height: 12),
                AppTextField(labelText: 'Shift (optional)', hintText: 'e.g. Day 7am – 7pm', controller: _shiftController, prefixIcon: Icons.schedule_rounded),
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
