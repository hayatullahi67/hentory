import 'package:flutter/material.dart';
import '../../core/constants/enums.dart';
import '../../core/models/account_models.dart';
import '../../core/services/account_service.dart';
import '../../core/services/directory_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/picker_sheet.dart';
import '../../core/widgets/widgets.dart';
import '../auth/auth_flow.dart';

/// Edit the profile. Everyone can change their name and phone; on top of
/// that, what can be changed depends on the account in use:
/// - estate admin: the estate's name, address, city and number of houses;
/// - school admin: the school's name, type and location;
/// - event organiser: the organiser's name and description;
/// - resident: ask to move to another house (the estate admin approves);
/// - teacher: ask to move to another class (the school admin approves).
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  static const _schoolTypes = {'nursery': 'Nursery', 'primary': 'Primary', 'secondary': 'Secondary', 'other': 'Other'};

  final _formKey = GlobalKey<FormState>();
  final AppUser _user = AccountService.instance.user!;
  final Membership? _account = AccountService.instance.activeMembership;

  late final _nameController = TextEditingController(text: _user.fullName);
  late final _phoneController = TextEditingController(text: _user.phone ?? '');
  late final _orgNameController = TextEditingController(text: _org?.name ?? '');
  late final _addressController = TextEditingController(text: _org?.address ?? '');
  late final _cityController = TextEditingController(text: _org?.city ?? '');
  late final _housesController = TextEditingController(text: _org?.totalHouses?.toString() ?? '');
  late final _descriptionController = TextEditingController(text: _org?.description ?? '');
  late String? _schoolType = _org?.schoolType;

  PickItem? _newStreet;
  PickItem? _newHouse;
  PickItem? _newClass;
  bool _isSaving = false;

  OrganizationSummary? get _org => _account?.organization;
  UserRole? get _role => _account?.role;

  @override
  void dispose() {
    for (final controller in [
      _nameController,
      _phoneController,
      _orgNameController,
      _addressController,
      _cityController,
      _housesController,
      _descriptionController,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  /// Only what actually changed is sent.
  Map<String, dynamic> _changes() {
    final changes = <String, dynamic>{};
    void text(String key, TextEditingController controller, String? before) {
      final value = controller.text.trim();
      if (value != (before ?? '')) changes[key] = value;
    }

    text('fullName', _nameController, _user.fullName);
    final phone = _phoneController.text.trim();
    if (phone != (_user.phone ?? '')) changes['phone'] = phone.isEmpty ? null : phone;

    final org = _org;
    switch (_role) {
      case UserRole.estateAdmin:
        text('estateName', _orgNameController, org?.name);
        text('address', _addressController, org?.address);
        text('city', _cityController, org?.city);
        final houses = int.tryParse(_housesController.text.trim());
        if (houses != null && houses != org?.totalHouses) changes['totalHouses'] = houses;
      case UserRole.schoolAdmin:
        text('schoolName', _orgNameController, org?.name);
        text('location', _addressController, org?.address);
        if (_schoolType != null && _schoolType != org?.schoolType) changes['schoolType'] = _schoolType;
      case UserRole.eventOrganizer:
        text('organizerName', _orgNameController, org?.name);
        text('description', _descriptionController, org?.description);
      case UserRole.resident:
        if (_newHouse != null) {
          changes['streetId'] = _newStreet!.id;
          changes['houseId'] = _newHouse!.id;
        }
      case UserRole.teacher:
        if (_newClass != null) changes['classId'] = _newClass!.id;
      default:
        break;
    }
    return changes;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final changes = _changes();
    if (changes.isEmpty) {
      Navigator.pop(context);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);
    try {
      final message = await AccountService.instance.updateProfile(changes);
      if (!mounted) return;
      showSuccessSnack(context, message);
      Navigator.pop(context);
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _pickStreet() async {
    final estateId = _org!.id;
    final picked = await showPickerSheet(
      context,
      title: 'Select Your New Street',
      load: (_) => DirectoryService.instance.streets(estateId),
      emptyMessage: 'Your estate has not added its streets yet.',
    );
    if (picked != null && picked.id != _newStreet?.id) {
      setState(() {
        _newStreet = picked;
        _newHouse = null;
      });
    }
  }

  Future<void> _pickHouse() async {
    final street = _newStreet;
    if (street == null) return;
    final picked = await showPickerSheet(
      context,
      title: 'Select Your New House',
      load: (_) => DirectoryService.instance.houses(_org!.id, street.id),
      emptyMessage: 'No houses on this street yet.',
    );
    if (picked != null) setState(() => _newHouse = picked);
  }

  Future<void> _pickClass() async {
    final schoolId = _org!.id;
    final picked = await showPickerSheet(
      context,
      title: 'Select Your New Class',
      load: (_) => DirectoryService.instance.classes(schoolId),
      emptyMessage: 'Your school has not added its classes yet.',
    );
    if (picked != null) setState(() => _newClass = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _heading('About you'),
                      AppTextField(
                        labelText: 'Full Name',
                        controller: _nameController,
                        prefixIcon: Icons.person_outline_rounded,
                        validator: (v) => (v ?? '').trim().length < 2 ? 'Enter your full name' : null,
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        labelText: 'Phone Number (optional)',
                        hintText: 'e.g. +234 803 123 4567',
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        prefixIcon: Icons.phone_android_rounded,
                        validator: (v) {
                          final phone = (v ?? '').replaceAll(RegExp(r'[\s\-().]'), '');
                          if (phone.isEmpty) return null;
                          return RegExp(r'^\+?[0-9]{7,15}$').hasMatch(phone) ? null : 'Please enter a valid phone number';
                        },
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'To change your sign-in email, use "Change email address" on your profile.',
                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                      ..._roleFields(),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: AppButton(text: 'Save Changes', isLoading: _isSaving, onPressed: _save),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _roleFields() {
    final account = _account;
    if (account == null) return const [];
    String? Function(String?) required(String label) => (v) => (v ?? '').trim().length < 2 ? '$label is required' : null;

    switch (account.role) {
      case UserRole.estateAdmin:
        return [
          _heading('Your estate'),
          AppTextField(labelText: 'Estate Name', controller: _orgNameController, validator: required('Estate name')),
          const SizedBox(height: 14),
          AppTextField(labelText: 'Estate Address', controller: _addressController, validator: required('Address')),
          const SizedBox(height: 14),
          AppTextField(labelText: 'City / State', controller: _cityController, validator: required('City/State')),
          const SizedBox(height: 14),
          AppTextField(
            labelText: 'Total Number of Houses',
            controller: _housesController,
            keyboardType: TextInputType.number,
            validator: (v) => (int.tryParse((v ?? '').trim()) ?? 0) < 1 ? 'Enter the number of houses' : null,
          ),
        ];
      case UserRole.schoolAdmin:
        return [
          _heading('Your school'),
          AppTextField(labelText: 'School Name', controller: _orgNameController, validator: required('School name')),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _schoolTypes.containsKey(_schoolType) ? _schoolType : null,
            isExpanded: true,
            dropdownColor: AppColors.surface,
            decoration: const InputDecoration(labelText: 'School Type', prefixIcon: Icon(Icons.category_rounded, size: 20)),
            items: _schoolTypes.entries
                .map((entry) => DropdownMenuItem(value: entry.key, child: Text(entry.value, style: const TextStyle(color: AppColors.textPrimary))))
                .toList(),
            onChanged: (value) => setState(() => _schoolType = value),
          ),
          const SizedBox(height: 14),
          AppTextField(labelText: 'School Location', controller: _addressController, validator: required('Location')),
        ];
      case UserRole.eventOrganizer:
        return [
          _heading('Your organisation'),
          AppTextField(labelText: 'Organizer Name / Company', controller: _orgNameController, validator: required('Organizer name')),
          const SizedBox(height: 14),
          AppTextField(labelText: 'Description', controller: _descriptionController, validator: required('Description')),
        ];
      case UserRole.resident:
        return [
          _heading('Your house'),
          _info('You live at ${account.detail ?? 'your house'}. Moving needs your estate admin\'s approval.'),
          if (account.pendingChange != null) _info('Already requested: ${account.pendingChange} (waiting for approval).'),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _pickButton(_newStreet?.label ?? 'New street', _pickStreet)),
              const SizedBox(width: 12),
              Expanded(child: _pickButton(_newHouse?.label ?? 'New house', _newStreet == null ? null : _pickHouse)),
            ],
          ),
          if (_newStreet != null && _newHouse == null)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Now pick the house.', style: TextStyle(fontSize: 12, color: AppColors.pending)),
            ),
        ];
      case UserRole.teacher:
        return [
          _heading('Your class'),
          _info('You teach ${account.detail ?? 'your class'}. Changing class needs your school admin\'s approval.'),
          if (account.pendingChange != null) _info('Already requested: ${account.pendingChange} (waiting for approval).'),
          const SizedBox(height: 10),
          _pickButton(_newClass?.label ?? 'Ask to move to another class', _pickClass),
        ];
      default:
        return const [];
    }
  }

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 12),
        child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
      );

  Widget _info(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4)),
      );

  Widget _pickButton(String label, VoidCallback? onTap) => OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: AppColors.border),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Text(label, style: const TextStyle(color: AppColors.textPrimary), overflow: TextOverflow.ellipsis),
      );
}
