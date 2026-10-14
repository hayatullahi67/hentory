import 'package:flutter/material.dart';
import '../../core/constants/enums.dart';
import '../../core/models/account_models.dart';
import '../../core/services/account_service.dart';
import '../../core/services/directory_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/picker_sheet.dart';
import '../../core/widgets/widgets.dart';
import 'auth_flow.dart';
import 'forgot_password_screen.dart';

/// Sign-up in two steps: personal details, then the role and what that role
/// needs (a new estate's details, or the estate, street and house to join...).
///
/// Signing up with an email that already has an account adds this
/// registration to that account, once its password is entered.
class RegisterScreen extends StatefulWidget {
  final UserRole selectedRole;

  const RegisterScreen({super.key, this.selectedRole = UserRole.resident});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const _schoolTypes = {
    'nursery': 'Nursery',
    'primary': 'Primary',
    'secondary': 'Secondary',
    'other': 'Other',
  };

  final _step1FormKey = GlobalKey<FormState>();
  final _step2FormKey = GlobalKey<FormState>();

  int _currentStep = 0;
  late OrganizationType _selectedOrgType;
  late UserRole _selectedRole;

  // Step 1
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // New organisation details (admin roles)
  final _estateNameController = TextEditingController();
  final _estateAddressController = TextEditingController();
  final _estateCityController = TextEditingController();
  final _estateHousesController = TextEditingController();
  final _schoolNameController = TextEditingController();
  final _schoolLocationController = TextEditingController();
  String? _schoolType;
  final _organizerNameController = TextEditingController();
  final _organizerDescriptionController = TextEditingController();

  // Things picked from the backend's lists (joining roles)
  PickItem? _estate;
  PickItem? _street;
  PickItem? _house;
  PickItem? _school;
  PickItem? _schoolClass;
  PickItem? _event;

  bool _isLoading = false;

  /// True when an already signed-in user is adding another registration.
  bool get _isJoining => AccountService.instance.isSignedIn;

  @override
  void initState() {
    super.initState();
    final initialRole = widget.selectedRole == UserRole.superAdmin ? UserRole.resident : widget.selectedRole;
    _selectedOrgType = getOrganizationTypeForRole(initialRole);
    _selectedRole = _selectedOrgType.availableRoles.contains(initialRole) ? initialRole : _selectedOrgType.availableRoles.first;

    final user = AccountService.instance.user;
    if (user != null) {
      _nameController.text = user.fullName;
      _emailController.text = user.email;
      _phoneController.text = user.phone ?? '';
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _nameController,
      _emailController,
      _phoneController,
      _passwordController,
      _confirmPasswordController,
      _estateNameController,
      _estateAddressController,
      _estateCityController,
      _estateHousesController,
      _schoolNameController,
      _schoolLocationController,
      _organizerNameController,
      _organizerDescriptionController,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _selectOrganizationType(OrganizationType type) {
    if (_selectedOrgType == type) return;
    setState(() {
      _selectedOrgType = type;
      if (!_selectedOrgType.availableRoles.contains(_selectedRole)) {
        _selectedRole = _selectedOrgType.availableRoles.first;
      }
    });
  }

  // ---------------------------------------------------------------------------
  // Pickers
  // ---------------------------------------------------------------------------

  Future<void> _pickEstate() async {
    final picked = await showPickerSheet(
      context,
      title: 'Select Your Estate',
      searchable: true,
      load: (search) => DirectoryService.instance.estates(search: search),
      emptyMessage: 'No estates are open for sign-up yet.',
    );
    if (picked != null && picked.id != _estate?.id) {
      setState(() {
        _estate = picked;
        _street = null;
        _house = null;
      });
    }
  }

  Future<void> _pickStreet() async {
    final estate = _estate;
    if (estate == null) return _hint('Select your estate first.');
    final picked = await showPickerSheet(
      context,
      title: 'Select Your Street',
      load: (_) => DirectoryService.instance.streets(estate.id),
      emptyMessage: 'This estate has not added its streets yet. Ask your estate admin.',
    );
    if (picked != null && picked.id != _street?.id) {
      setState(() {
        _street = picked;
        _house = null;
      });
    }
  }

  Future<void> _pickHouse() async {
    final estate = _estate;
    final street = _street;
    if (estate == null || street == null) return _hint('Select your street first.');
    final picked = await showPickerSheet(
      context,
      title: 'Select Your House on ${street.label}',
      load: (_) => DirectoryService.instance.houses(estate.id, street.id),
      emptyMessage: 'No houses have been added on this street yet.',
    );
    if (picked != null) setState(() => _house = picked);
  }

  Future<void> _pickSchool() async {
    final picked = await showPickerSheet(
      context,
      title: 'Select the School',
      searchable: true,
      load: (search) => DirectoryService.instance.schools(search: search),
      emptyMessage: 'No schools are open for sign-up yet.',
    );
    if (picked != null && picked.id != _school?.id) {
      setState(() {
        _school = picked;
        _schoolClass = null;
      });
    }
  }

  Future<void> _pickClass() async {
    final school = _school;
    if (school == null) return _hint('Select your school first.');
    final picked = await showPickerSheet(
      context,
      title: 'Select Your Class',
      load: (_) => DirectoryService.instance.classes(school.id),
      emptyMessage: 'This school has not added its classes yet. Ask your school admin.',
    );
    if (picked != null) setState(() => _schoolClass = picked);
  }

  Future<void> _pickEvent() async {
    final picked = await showPickerSheet(
      context,
      title: 'Select the Event',
      searchable: true,
      load: (search) => DirectoryService.instance.events(search: search),
      emptyMessage: 'No upcoming events are open for sign-up yet.',
    );
    if (picked != null) setState(() => _event = picked);
  }

  void _hint(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
  }

  // ---------------------------------------------------------------------------
  // Submit
  // ---------------------------------------------------------------------------

  void _goToStep2() {
    if (_step1FormKey.currentState!.validate()) setState(() => _currentStep = 1);
  }

  void _goToStep1() => setState(() => _currentStep = 0);

  Map<String, dynamic> _buildBody() {
    final phone = _phoneController.text.trim();
    return {
      'fullName': _nameController.text.trim(),
      'email': _emailController.text.trim(),
      if (phone.isNotEmpty) 'phone': phone,
      'password': _passwordController.text,
      'organizationType': _selectedOrgType.name,
      'role': _selectedRole.apiKey,
      ...switch (_selectedRole) {
        UserRole.estateAdmin => {
            'estateName': _estateNameController.text.trim(),
            'address': _estateAddressController.text.trim(),
            'city': _estateCityController.text.trim(),
            'totalHouses': int.parse(_estateHousesController.text.trim()),
          },
        UserRole.resident => {'estateId': _estate!.id, 'streetId': _street!.id, 'houseId': _house!.id},
        UserRole.estateSecurity => {'estateId': _estate!.id},
        UserRole.schoolAdmin => {
            'schoolName': _schoolNameController.text.trim(),
            'schoolType': _schoolType,
            'location': _schoolLocationController.text.trim(),
          },
        UserRole.teacher => {'schoolId': _school!.id, 'classId': _schoolClass!.id},
        UserRole.parent || UserRole.schoolSecurity => {'schoolId': _school!.id},
        UserRole.eventOrganizer => {
            'organizerName': _organizerNameController.text.trim(),
            'description': _organizerDescriptionController.text.trim(),
          },
        UserRole.eventSecurity => {'eventId': _event!.id},
        UserRole.superAdmin => const <String, dynamic>{},
      },
    };
  }

  Future<void> _handleRegistration() async {
    if (!_step2FormKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);
    try {
      await AccountService.instance.register(_buildBody());
      if (!mounted) return;
      showSuccessSnack(
        context,
        _isJoining ? 'Registration added to your account.' : 'Account created! Welcome to PassPoint.',
      );
      continueAfterSignIn(context);
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ---------------------------------------------------------------------------
  // Step 1
  // ---------------------------------------------------------------------------

  Widget _buildStep1() {
    return Form(
      key: _step1FormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _isJoining ? 'Join another organisation' : 'Create your account',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textPrimary, letterSpacing: -0.3),
          ),
          const SizedBox(height: 4),
          Text(
            _isJoining
                ? 'Enter your current password to add this registration to your account'
                : 'Select your organization type to get started',
            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 18),

          const Text('Organization Type', style: TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          DropdownButtonFormField<OrganizationType>(
            key: ValueKey(_selectedOrgType),
            initialValue: _selectedOrgType,
            isExpanded: true,
            dropdownColor: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            icon: const Icon(Icons.arrow_drop_down_rounded, color: AppColors.textSecondary, size: 28),
            decoration: InputDecoration(prefixIcon: Icon(_selectedOrgType.icon, color: AppColors.textSecondary, size: 20)),
            items: OrganizationType.values.map((orgType) {
              return DropdownMenuItem<OrganizationType>(
                value: orgType,
                child: Row(
                  children: [
                    Icon(orgType.icon, size: 18, color: AppColors.textSecondary),
                    const SizedBox(width: 10),
                    Text(orgType.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
                  ],
                ),
              );
            }).toList(),
            selectedItemBuilder: (context) => OrganizationType.values
                .map((orgType) => Align(
                      alignment: Alignment.centerLeft,
                      child: Text(orgType.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
                    ))
                .toList(),
            onChanged: (val) {
              if (val != null) _selectOrganizationType(val);
            },
          ),
          const SizedBox(height: 22),

          AppTextField(
            labelText: 'Full Name',
            hintText: 'e.g. John Doe',
            controller: _nameController,
            prefixIcon: Icons.person_outline_rounded,
            validator: (v) => (v ?? '').trim().length < 2 ? 'Please enter your full name' : null,
          ),
          const SizedBox(height: 14),
          AppTextField(
            labelText: 'Email Address',
            hintText: 'e.g. name@domain.com',
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            prefixIcon: Icons.alternate_email_rounded,
            readOnly: _isJoining,
            validator: (v) {
              final email = (v ?? '').trim();
              if (email.isEmpty) return 'Please enter your email address';
              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) return 'Please enter a valid email';
              return null;
            },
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
          const SizedBox(height: 14),
          AppTextField(
            labelText: _isJoining ? 'Your Current Password' : 'Password',
            hintText: _isJoining ? 'The password you sign in with' : 'At least 8 characters',
            controller: _passwordController,
            isPassword: true,
            prefixIcon: Icons.lock_outline_rounded,
            validator: _isJoining ? (v) => (v ?? '').isEmpty ? 'Enter your password' : null : validateNewPassword,
          ),
          if (!_isJoining) ...[
            const SizedBox(height: 14),
            AppTextField(
              labelText: 'Confirm Password',
              hintText: 'Re-enter your password',
              controller: _confirmPasswordController,
              isPassword: true,
              textInputAction: TextInputAction.done,
              prefixIcon: Icons.lock_clock_outlined,
              validator: (v) => v != _passwordController.text ? 'Passwords do not match' : null,
            ),
          ],
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Step 2
  // ---------------------------------------------------------------------------

  Widget _buildStep2() {
    return Form(
      key: _step2FormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Select your role',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textPrimary, letterSpacing: -0.3),
          ),
          const SizedBox(height: 4),
          Text(
            'How will you be using Passpoint in your ${_selectedOrgType.title}?',
            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 18),
          Text(
            'Select Role in ${_selectedOrgType.title}',
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<UserRole>(
            key: ValueKey('$_selectedOrgType-$_selectedRole'),
            initialValue: _selectedRole,
            isExpanded: true,
            dropdownColor: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            icon: const Icon(Icons.arrow_drop_down_rounded, color: AppColors.textSecondary, size: 28),
            decoration: InputDecoration(prefixIcon: Icon(_selectedRole.icon, color: AppColors.textSecondary, size: 20)),
            items: _selectedOrgType.availableRoles.map((role) {
              return DropdownMenuItem<UserRole>(
                value: role,
                child: Row(
                  children: [
                    Icon(role.icon, size: 18, color: AppColors.textSecondary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(role.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
                    ),
                  ],
                ),
              );
            }).toList(),
            selectedItemBuilder: (context) => _selectedOrgType.availableRoles
                .map((role) => Align(
                      alignment: Alignment.centerLeft,
                      child: Text(role.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
                    ))
                .toList(),
            onChanged: (val) {
              if (val != null) setState(() => _selectedRole = val);
            },
          ),
          _buildRoleSpecificFields(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  /// A read-only field that opens a list from the backend when tapped.
  Widget _pickerField({
    required String label,
    required String hint,
    required PickItem? value,
    required VoidCallback onTap,
    required String requiredMessage,
    IconData? icon,
  }) {
    return AppTextField(
      key: ValueKey('$label-${value?.id}'),
      labelText: label,
      hintText: hint,
      controller: TextEditingController(text: value?.label ?? ''),
      readOnly: true,
      prefixIcon: icon,
      suffixIcon: const Icon(Icons.arrow_drop_down_rounded, color: AppColors.textSecondary),
      onTap: onTap,
      validator: (_) => value == null ? requiredMessage : null,
    );
  }

  Widget _buildRoleSpecificFields() {
    const divider = Divider(color: AppColors.border, height: 28);
    switch (_selectedRole) {
      case UserRole.estateAdmin:
        return Column(
          key: const ValueKey('estateAdminFields'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            divider,
            AppTextField(
              labelText: 'Estate Name',
              hintText: 'e.g. Greenwood Heights',
              controller: _estateNameController,
              validator: (v) => (v ?? '').trim().length < 2 ? 'Estate Name is required' : null,
            ),
            const SizedBox(height: 14),
            AppTextField(
              labelText: 'Estate Physical Address',
              hintText: 'Plot/Street name',
              controller: _estateAddressController,
              validator: (v) => (v ?? '').trim().length < 2 ? 'Address is required' : null,
            ),
            const SizedBox(height: 14),
            AppTextField(
              labelText: 'City / State',
              hintText: 'e.g. Ikeja, Lagos',
              controller: _estateCityController,
              validator: (v) => (v ?? '').trim().length < 2 ? 'City/State is required' : null,
            ),
            const SizedBox(height: 14),
            AppTextField(
              labelText: 'Total Number of Houses',
              hintText: 'e.g. 150',
              controller: _estateHousesController,
              keyboardType: TextInputType.number,
              validator: (v) {
                final count = int.tryParse((v ?? '').trim());
                if (count == null) return 'Enter the number of houses';
                if (count < 1) return 'Must be at least 1';
                return null;
              },
            ),
          ],
        );

      case UserRole.resident:
        return Column(
          key: const ValueKey('residentFields'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            divider,
            _pickerField(
              label: 'Select Estate',
              hint: 'Tap to choose your estate',
              value: _estate,
              onTap: _pickEstate,
              icon: Icons.location_on_rounded,
              requiredMessage: 'Estate selection is required',
            ),
            const SizedBox(height: 14),
            // Streets and houses are uploaded by the estate admin; residents only select
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _pickerField(
                    label: 'Street',
                    hint: 'Select street',
                    value: _street,
                    onTap: _pickStreet,
                    requiredMessage: 'Street is required',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _pickerField(
                    label: 'House / Unit',
                    hint: 'Select house',
                    value: _house,
                    onTap: _pickHouse,
                    requiredMessage: 'House is required',
                  ),
                ),
              ],
            ),
          ],
        );

      case UserRole.estateSecurity:
        return Column(
          key: const ValueKey('estateSecurityFields'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            divider,
            _pickerField(
              label: 'Select Estate',
              hint: 'The estate you guard',
              value: _estate,
              onTap: _pickEstate,
              icon: Icons.location_city_rounded,
              requiredMessage: 'Estate selection is required',
            ),
            _securityNote(),
          ],
        );

      case UserRole.schoolAdmin:
        return Column(
          key: const ValueKey('schoolAdminFields'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            divider,
            AppTextField(
              labelText: 'School Name',
              hintText: 'e.g. Brookside International School',
              controller: _schoolNameController,
              validator: (v) => (v ?? '').trim().length < 2 ? 'School Name is required' : null,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _schoolType,
              isExpanded: true,
              dropdownColor: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              decoration: const InputDecoration(labelText: 'School Type', prefixIcon: Icon(Icons.category_rounded, size: 20)),
              items: _schoolTypes.entries
                  .map((entry) => DropdownMenuItem(
                        value: entry.key,
                        child: Text(entry.value, style: const TextStyle(color: AppColors.textPrimary)),
                      ))
                  .toList(),
              onChanged: (value) => setState(() => _schoolType = value),
              validator: (value) => value == null ? 'Select the school type' : null,
            ),
            const SizedBox(height: 14),
            AppTextField(
              labelText: 'School Location / Address',
              hintText: 'e.g. 12 Allen Avenue, Ikeja',
              controller: _schoolLocationController,
              validator: (v) => (v ?? '').trim().length < 2 ? 'School location is required' : null,
            ),
          ],
        );

      case UserRole.teacher:
        return Column(
          key: const ValueKey('teacherFields'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            divider,
            _pickerField(
              label: 'Select School',
              hint: 'Select your school',
              value: _school,
              onTap: _pickSchool,
              icon: Icons.school_rounded,
              requiredMessage: 'School is required',
            ),
            const SizedBox(height: 14),
            _pickerField(
              label: 'Your Class',
              hint: 'Select your class',
              value: _schoolClass,
              onTap: _pickClass,
              icon: Icons.class_rounded,
              requiredMessage: 'Class is required',
            ),
          ],
        );

      case UserRole.parent:
      case UserRole.schoolSecurity:
        return Column(
          key: ValueKey('${_selectedRole.name}Fields'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            divider,
            _pickerField(
              label: 'Select School',
              hint: _selectedRole == UserRole.parent ? "Your child's school" : 'The school you guard',
              value: _school,
              onTap: _pickSchool,
              icon: Icons.school_rounded,
              requiredMessage: 'School is required',
            ),
            if (_selectedRole == UserRole.parent)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text(
                  'Once the school approves you, you can add your children from your dashboard.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              )
            else
              _securityNote(),
          ],
        );

      case UserRole.eventOrganizer:
        return Column(
          key: const ValueKey('eventOrganizerFields'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            divider,
            AppTextField(
              labelText: 'Organizer Name / Company',
              hintText: 'e.g. Royal Events Ltd',
              controller: _organizerNameController,
              validator: (v) => (v ?? '').trim().length < 2 ? 'Organizer name is required' : null,
            ),
            const SizedBox(height: 14),
            AppTextField(
              labelText: 'Description',
              hintText: 'What events you run, website, support phone...',
              controller: _organizerDescriptionController,
              validator: (v) => (v ?? '').trim().length < 2 ? 'A short description is required' : null,
            ),
          ],
        );

      case UserRole.eventSecurity:
        return Column(
          key: const ValueKey('eventSecurityFields'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            divider,
            _pickerField(
              label: 'Select Event',
              hint: 'The event you are working',
              value: _event,
              onTap: _pickEvent,
              icon: Icons.event_rounded,
              requiredMessage: 'Event selection is required',
            ),
            _securityNote(),
          ],
        );

      case UserRole.superAdmin:
        return const SizedBox.shrink();
    }
  }

  Widget _securityNote() {
    return const Padding(
      padding: EdgeInsets.only(top: 10),
      child: Text(
        'Your full name from step 1 is shown on every gate decision you make.',
        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => _currentStep == 1 ? _goToStep1() : Navigator.pop(context),
        ),
        title: const Text('Register'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryGold.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _currentStep == 0 ? 'Step 1 of 2' : 'Step 2 of 2',
                  style: const TextStyle(color: AppColors.primaryGold, fontWeight: FontWeight.w700, fontSize: 12),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: PopScope(
          canPop: _currentStep == 0,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop && _currentStep == 1) _goToStep1();
          },
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: _currentStep == 0
                        ? KeyedSubtree(key: const ValueKey('step1'), child: _buildStep1())
                        : KeyedSubtree(key: const ValueKey('step2'), child: _buildStep2()),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(20.0),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(top: BorderSide(color: AppColors.border, width: 1)),
                ),
                child: _currentStep == 0
                    ? AppButton(text: 'Continue', onPressed: _goToStep2)
                    : AppButton(text: 'Complete Registration', isLoading: _isLoading, onPressed: _handleRegistration),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
