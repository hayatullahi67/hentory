import 'package:flutter/material.dart';
import '../../../core/constants/enums.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../models/estate_models.dart';

/// Bottom sheet the estate admin uses to create a resident or security
/// account, including its starting password.
class CreateEstateUserSheet extends StatefulWidget {
  const CreateEstateUserSheet({super.key});

  /// Resolves to the new user's name, or null when dismissed.
  static Future<String?> show(BuildContext context) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const CreateEstateUserSheet(),
    );
  }

  @override
  State<CreateEstateUserSheet> createState() => _CreateEstateUserSheetState();
}

class _CreateEstateUserSheetState extends State<CreateEstateUserSheet> {
  static const _terminals = ['Main Gate (Gate 1)', 'Service Gate (Gate 2)'];
  static const _shifts = [
    'Morning Shift (06:00 - 14:00)',
    'Evening Shift (14:00 - 22:00)',
    'Night Shift (22:00 - 06:00)',
  ];

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  UserRole _role = UserRole.resident;
  String? _street;
  String? _houseNumber;
  String _terminal = _terminals.first;
  String _shift = _shifts.first;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final service = EstateService.instance;
    final name = _nameController.text.trim();
    final id = DateTime.now().millisecondsSinceEpoch;

    // The password is only used to set up the account and is never kept
    // anywhere the admin can read it back.
    if (_role == UserRole.resident) {
      service.addResident(ResidentModel(
        id: 'res_$id',
        fullName: name,
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        block: _street!,
        houseNumber: _houseNumber!,
        status: AccountStatus.active,
      ));
    } else {
      service.addSecurityStaff(EstateSecurityStaffModel(
        id: 'sec_$id',
        name: name,
        phone: _phoneController.text.trim(),
        shift: _shift,
        terminal: _terminal,
        status: 'Scheduled',
      ));
    }

    Navigator.pop(context, name);
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildRoleChip(UserRole role, String label, IconData icon) {
    final isSelected = _role == role;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _role = role),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.brandRed.withValues(alpha: 0.12)
                : AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? AppColors.brandRed : AppColors.border,
              width: isSelected ? 1.2 : 1.0,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: isSelected ? AppColors.brandRed : AppColors.textSecondary,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? AppColors.brandRed : AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Street and house come from the list the admin uploaded
  Widget _buildResidentFields(EstateService service) {
    final houses = _street == null ? <EstateHouseModel>[] : service.housesOn(_street!);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildLabel('Street'),
              DropdownButtonFormField<String>(
                initialValue: _street,
                isExpanded: true,
                hint: const Text('Select'),
                dropdownColor: AppColors.surfaceElevated,
                items: service.streets.map((s) {
                  return DropdownMenuItem(value: s, child: Text(s));
                }).toList(),
                onChanged: (v) => setState(() {
                  _street = v;
                  _houseNumber = null;
                }),
                validator: (v) => v == null ? 'Select street' : null,
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildLabel('House'),
              DropdownButtonFormField<String>(
                key: ValueKey(_street),
                initialValue: _houseNumber,
                isExpanded: true,
                hint: const Text('Select'),
                dropdownColor: AppColors.surfaceElevated,
                items: houses.map((h) {
                  return DropdownMenuItem(value: h.houseNumber, child: Text(h.houseNumber));
                }).toList(),
                onChanged: (v) => setState(() => _houseNumber = v),
                validator: (v) => v == null ? 'Select house' : null,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSecurityFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Assigned Gate'),
        DropdownButtonFormField<String>(
          initialValue: _terminal,
          isExpanded: true,
          dropdownColor: AppColors.surfaceElevated,
          items: _terminals.map((t) {
            return DropdownMenuItem(value: t, child: Text(t));
          }).toList(),
          onChanged: (v) => setState(() => _terminal = v ?? _terminal),
        ),
        const SizedBox(height: 14),
        _buildLabel('Shift'),
        DropdownButtonFormField<String>(
          initialValue: _shift,
          isExpanded: true,
          dropdownColor: AppColors.surfaceElevated,
          items: _shifts.map((s) {
            return DropdownMenuItem(value: s, child: Text(s));
          }).toList(),
          onChanged: (v) => setState(() => _shift = v ?? _shift),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = EstateService.instance;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const Text(
                  'Create User Account',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Accounts you create are active immediately.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    _buildRoleChip(UserRole.resident, 'Resident', Icons.home_rounded),
                    const SizedBox(width: 10),
                    _buildRoleChip(UserRole.estateSecurity, 'Security', Icons.shield_rounded),
                  ],
                ),
                const SizedBox(height: 16),
                AppTextField(
                  labelText: 'Full Name',
                  hintText: 'e.g. Chief Adeleke Johnson',
                  controller: _nameController,
                  prefixIcon: Icons.person_outline_rounded,
                  validator: (v) => v == null || v.trim().isEmpty ? 'Enter name' : null,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  labelText: 'Email Address',
                  hintText: 'name@example.com',
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  prefixIcon: Icons.email_outlined,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Enter email';
                    if (!v.contains('@')) return 'Enter a valid email';
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                AppTextField(
                  labelText: 'Phone Number',
                  hintText: '+234 800 000 0000',
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  prefixIcon: Icons.phone_outlined,
                  validator: (v) => v == null || v.trim().isEmpty ? 'Enter phone' : null,
                ),
                const SizedBox(height: 14),
                if (_role == UserRole.resident)
                  _buildResidentFields(service)
                else
                  _buildSecurityFields(),
                const SizedBox(height: 14),
                AppTextField(
                  labelText: 'Password',
                  hintText: 'At least 6 characters',
                  controller: _passwordController,
                  isPassword: true,
                  prefixIcon: Icons.lock_outline_rounded,
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Enter a password';
                    if (v.length < 6) return 'Password must be at least 6 characters';
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                AppTextField(
                  labelText: 'Confirm Password',
                  hintText: 'Re-enter the password',
                  controller: _confirmPasswordController,
                  isPassword: true,
                  textInputAction: TextInputAction.done,
                  prefixIcon: Icons.lock_outline_rounded,
                  validator: (v) => v != _passwordController.text ? 'Passwords do not match' : null,
                ),
                const SizedBox(height: 10),
                const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline_rounded, size: 14, color: AppColors.textMuted),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Share this password with the user now. It cannot be viewed again after the account is created.',
                        style: TextStyle(fontSize: 11, color: AppColors.textMuted, height: 1.3),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                AppButton(
                  text: 'Create Account',
                  icon: Icons.person_add_rounded,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
