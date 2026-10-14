import 'package:flutter/material.dart';
import '../../core/constants/enums.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../estate/models/estate_models.dart';
import '../super_admin/models/super_admin_models.dart';
import 'auth_routes.dart';

class RegisterScreen extends StatefulWidget {
  final UserRole selectedRole;

  const RegisterScreen({super.key, this.selectedRole = UserRole.resident});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _step1FormKey = GlobalKey<FormState>();
  final _step2FormKey = GlobalKey<FormState>();

  int _currentStep = 0; // 0: Step 1 (Account & Org), 1: Step 2 (Role & Profile)
  late OrganizationType _selectedOrgType;
  late UserRole _selectedRole;

  // Step 1 Controllers
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // Estate Admin Controllers
  final _estateNameController = TextEditingController();
  final _estateAddressController = TextEditingController();
  final _estateCityController = TextEditingController();
  final _estateHousesController = TextEditingController();

  // Resident Controllers
  final _residentEstateController = TextEditingController();
  final _residentBlockController = TextEditingController();
  final _residentHouseController = TextEditingController();

  // School Admin Controllers
  final _schoolNameController = TextEditingController();
  final _schoolTypeController = TextEditingController();
  final _schoolAddressController = TextEditingController();

  // Teacher Controllers
  final _teacherSchoolController = TextEditingController();
  final _teacherClassController = TextEditingController();

  // Security Controllers
  final _securityOrgNameController = TextEditingController();
  final _securityGuardIdController = TextEditingController();

  // Event Organizer Controllers
  final _organizerNameController = TextEditingController();
  final _organizerDetailsController = TextEditingController();

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    var initialRole = widget.selectedRole;
    if (initialRole == UserRole.parent) {
      initialRole = UserRole.schoolAdmin;
    }
    _selectedOrgType = getOrganizationTypeForRole(initialRole);
    if (!_selectedOrgType.availableRoles.contains(initialRole)) {
      _selectedRole = _selectedOrgType.availableRoles.first;
    } else {
      _selectedRole = initialRole;
    }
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

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _estateNameController.dispose();
    _estateAddressController.dispose();
    _estateCityController.dispose();
    _estateHousesController.dispose();
    _residentEstateController.dispose();
    _residentBlockController.dispose();
    _residentHouseController.dispose();
    _schoolNameController.dispose();
    _schoolTypeController.dispose();
    _schoolAddressController.dispose();
    _teacherSchoolController.dispose();
    _teacherClassController.dispose();
    _securityOrgNameController.dispose();
    _securityGuardIdController.dispose();
    _organizerNameController.dispose();
    _organizerDetailsController.dispose();
    super.dispose();
  }

  // Verification lists for dropdown simulations
  final List<String> _mockEstates = [
    'Greenwood Heights Estate',
    'Oakwood Valley Estate',
    'Sherwood Luxury Residences',
    'Summit View Heights',
  ];

  final List<String> _mockSchools = [
    'St. Jude Academy',
    'Brookside International School',
    'Kingsway Science High',
    'Lighthouse Prep School',
  ];

  void _showSelectorDialog({
    required String title,
    required List<String> options,
    required TextEditingController controller,
    VoidCallback? onSelected,
  }) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const Divider(color: AppColors.border, height: 1),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  itemCount: options.length,
                  itemBuilder: (context, index) {
                    final option = options[index];
                    return ListTile(
                      title: Text(
                        option,
                        style: const TextStyle(color: AppColors.textPrimary),
                      ),
                      onTap: () {
                        setState(() {
                          if (controller.text != option) onSelected?.call();
                          controller.text = option;
                        });
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showHouseSelector() {
    final street = _residentBlockController.text.trim();
    if (street.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select your street first.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    _showSelectorDialog(
      title: 'Select Your House on $street',
      options: EstateService.instance
          .housesOn(street)
          .map((h) => h.houseNumber)
          .toList(),
      controller: _residentHouseController,
    );
  }

  void _goToStep2() {
    if (_step1FormKey.currentState!.validate()) {
      setState(() {
        _currentStep = 1;
      });
    }
  }

  void _goToStep1() {
    setState(() {
      _currentStep = 0;
    });
  }

  void _handleRegistration() {
    if (_step2FormKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });

          // Register new organization in SuperAdminService with pending activation
          if (_selectedRole == UserRole.estateAdmin) {
            SuperAdminService.instance.registerNewOrganization(
              name: _estateNameController.text.trim(),
              type: 'Estate',
              location: '${_estateAddressController.text.trim()}, ${_estateCityController.text.trim()}',
              adminName: _nameController.text.trim(),
              adminEmail: _emailController.text.trim(),
              adminPhone: _phoneController.text.trim(),
            );
          } else if (_selectedRole == UserRole.schoolAdmin) {
            SuperAdminService.instance.registerNewOrganization(
              name: _schoolNameController.text.trim(),
              type: 'School',
              location: _schoolAddressController.text.trim(),
              adminName: _nameController.text.trim(),
              adminEmail: _emailController.text.trim(),
              adminPhone: _phoneController.text.trim(),
            );
          } else if (_selectedRole == UserRole.eventOrganizer) {
            SuperAdminService.instance.registerNewOrganization(
              name: _organizerNameController.text.trim(),
              type: 'Event',
              location: _organizerDetailsController.text.trim(),
              adminName: _nameController.text.trim(),
              adminEmail: _emailController.text.trim(),
              adminPhone: _phoneController.text.trim(),
            );
          }

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Account created! Welcome to Passpoint (${_selectedRole.title})',
              ),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
            ),
          );

          // Route directly to the selected role's dashboard!
          final dashboard = getDashboardForRole(_selectedRole);

          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => dashboard),
            (route) => false,
          );
        }
      });
    }
  }

  Widget _buildStep1() {
    return Form(
      key: _step1FormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Create your account',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Select your organization type to get started',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 18),

          // Organization Type Dropdown
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Organization Type',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<OrganizationType>(
                key: ValueKey(_selectedOrgType),
                initialValue: _selectedOrgType,
                isExpanded: true,
                dropdownColor: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                icon: const Icon(
                  Icons.arrow_drop_down_rounded,
                  color: AppColors.textSecondary,
                  size: 28,
                ),
                decoration: InputDecoration(
                  prefixIcon: Icon(
                    _selectedOrgType.icon,
                    color: AppColors.textSecondary,
                    size: 20,
                  ),
                ),
                items: OrganizationType.values.map((orgType) {
                  return DropdownMenuItem<OrganizationType>(
                    value: orgType,
                    child: Row(
                      children: [
                        Icon(
                          orgType.icon,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          orgType.title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
                selectedItemBuilder: (context) {
                  return OrganizationType.values.map((orgType) {
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        orgType.title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    );
                  }).toList();
                },
                onChanged: (val) {
                  if (val != null) {
                    _selectOrganizationType(val);
                  }
                },
              ),
            ],
          ),

          const SizedBox(height: 22),

          // Full Name
          AppTextField(
            labelText: 'Full Name',
            hintText: 'e.g. John Doe',
            controller: _nameController,
            prefixIcon: Icons.person_outline_rounded,
            validator: (v) =>
                v!.trim().isEmpty ? 'Please enter your full name' : null,
          ),
          const SizedBox(height: 14),

          // Email Address
          AppTextField(
            labelText: 'Email Address',
            hintText: 'e.g. name@domain.com',
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            prefixIcon: Icons.alternate_email_rounded,
            validator: (v) {
              if (v!.trim().isEmpty) return 'Please enter your email address';
              final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
              if (!emailRegex.hasMatch(v.trim())) {
                return 'Please enter a valid email';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),

          // Phone Number
          AppTextField(
            labelText: 'Phone Number',
            hintText: 'e.g. +234 803 123 4567',
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            prefixIcon: Icons.phone_android_rounded,
            validator: (v) =>
                v!.trim().isEmpty ? 'Please enter your phone number' : null,
          ),
          const SizedBox(height: 14),

          // Password
          AppTextField(
            labelText: 'Password',
            hintText: 'At least 6 characters',
            controller: _passwordController,
            isPassword: true,
            prefixIcon: Icons.lock_outline_rounded,
            validator: (v) =>
                v!.length < 6 ? 'Password must be at least 6 characters' : null,
          ),
          const SizedBox(height: 14),

          // Confirm Password
          AppTextField(
            labelText: 'Confirm Password',
            hintText: 'Re-enter your password',
            controller: _confirmPasswordController,
            isPassword: true,
            textInputAction: TextInputAction.done,
            prefixIcon: Icons.lock_clock_outlined,
            validator: (v) {
              if (v != _passwordController.text) {
                return 'Passwords do not match';
              }
              return null;
            },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildStep2() {
    return Form(
      key: _step2FormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Select your role',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'How will you be using Passpoint in your ${_selectedOrgType.title}?',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 18),

          // Role Selection Dropdown
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Select Role in ${_selectedOrgType.title}',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<UserRole>(
                key: ValueKey('$_selectedOrgType-$_selectedRole'),
                initialValue: _selectedRole,
                isExpanded: true,
                dropdownColor: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                icon: const Icon(
                  Icons.arrow_drop_down_rounded,
                  color: AppColors.textSecondary,
                  size: 28,
                ),
                decoration: InputDecoration(
                  prefixIcon: Icon(
                    _selectedRole.icon,
                    color: AppColors.textSecondary,
                    size: 20,
                  ),
                ),
                items: _selectedOrgType.availableRoles.map((role) {
                  return DropdownMenuItem<UserRole>(
                    value: role,
                    child: Row(
                      children: [
                        Icon(
                          role.icon,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            role.title,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
                selectedItemBuilder: (context) {
                  return _selectedOrgType.availableRoles.map((role) {
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        role.title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    );
                  }).toList();
                },
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _selectedRole = val;
                    });
                  }
                },
              ),
            ],
          ),

          // Dynamic Role-Specific Fields
          _buildRoleSpecificFields(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildRoleSpecificFields() {
    switch (_selectedRole) {
      case UserRole.estateAdmin:
        return Column(
          key: const ValueKey('estateAdminFields'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Divider(color: AppColors.border, height: 28),
            AppTextField(
              labelText: 'Estate Name',
              hintText: 'e.g. Greenwood Heights',
              controller: _estateNameController,
              validator: (v) =>
                  v!.trim().isEmpty ? 'Estate Name is required' : null,
            ),
            const SizedBox(height: 14),
            AppTextField(
              labelText: 'Estate Physical Address',
              hintText: 'Plot/Street name',
              controller: _estateAddressController,
              validator: (v) =>
                  v!.trim().isEmpty ? 'Address is required' : null,
            ),
            const SizedBox(height: 14),
            AppTextField(
              labelText: 'City / State',
              hintText: 'e.g. Ikeja, Lagos',
              controller: _estateCityController,
              validator: (v) =>
                  v!.trim().isEmpty ? 'City/State is required' : null,
            ),
            const SizedBox(height: 14),
            AppTextField(
              labelText: 'Total Number of Houses',
              hintText: 'e.g. 150',
              controller: _estateHousesController,
              keyboardType: TextInputType.number,
              validator: (v) {
                if (v!.trim().isEmpty) return 'House count is required';
                if (int.tryParse(v) == null) return 'Must be a valid number';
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
            const Divider(color: AppColors.border, height: 28),
            AppTextField(
              labelText: 'Select Estate',
              hintText: 'Tap to choose your estate',
              controller: _residentEstateController,
              readOnly: true,
              prefixIcon: Icons.location_on_rounded,
              suffixIcon: const Icon(
                Icons.arrow_drop_down_rounded,
                color: AppColors.textSecondary,
              ),
              onTap: () => _showSelectorDialog(
                title: 'Select Residence Estate',
                options: _mockEstates,
                controller: _residentEstateController,
              ),
              validator: (v) =>
                  v!.trim().isEmpty ? 'Estate selection is required' : null,
            ),
            const SizedBox(height: 14),
            // Streets and houses are uploaded by the estate admin; residents only select
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: AppTextField(
                    labelText: 'Street',
                    hintText: 'Select street',
                    controller: _residentBlockController,
                    readOnly: true,
                    suffixIcon: const Icon(
                      Icons.arrow_drop_down_rounded,
                      color: AppColors.textSecondary,
                    ),
                    onTap: () => _showSelectorDialog(
                      title: 'Select Your Street',
                      options: EstateService.instance.streets,
                      controller: _residentBlockController,
                      onSelected: _residentHouseController.clear,
                    ),
                    validator: (v) =>
                        v!.trim().isEmpty ? 'Street is required' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppTextField(
                    labelText: 'House / Unit',
                    hintText: 'Select house',
                    controller: _residentHouseController,
                    readOnly: true,
                    suffixIcon: const Icon(
                      Icons.arrow_drop_down_rounded,
                      color: AppColors.textSecondary,
                    ),
                    onTap: _showHouseSelector,
                    validator: (v) =>
                        v!.trim().isEmpty ? 'House is required' : null,
                  ),
                ),
              ],
            ),
          ],
        );

      case UserRole.schoolAdmin:
        return Column(
          key: const ValueKey('schoolAdminFields'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Divider(color: AppColors.border, height: 28),
            AppTextField(
              labelText: 'School Name',
              hintText: 'e.g. Brookside International School',
              controller: _schoolNameController,
              validator: (v) =>
                  v!.trim().isEmpty ? 'School Name is required' : null,
            ),
            const SizedBox(height: 14),
            AppTextField(
              labelText: 'School Type / Classification',
              hintText: 'e.g. Primary & Secondary',
              controller: _schoolTypeController,
              validator: (v) =>
                  v!.trim().isEmpty ? 'School Type is required' : null,
            ),
            const SizedBox(height: 14),
            AppTextField(
              labelText: 'School Location / Address',
              hintText: 'Location details',
              controller: _schoolAddressController,
              validator: (v) =>
                  v!.trim().isEmpty ? 'School Address is required' : null,
            ),
          ],
        );

      case UserRole.teacher:
        return Column(
          key: const ValueKey('teacherFields'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Divider(color: AppColors.border, height: 28),
            AppTextField(
              labelText: 'Select Assigned School',
              hintText: 'Select your school',
              controller: _teacherSchoolController,
              readOnly: true,
              prefixIcon: Icons.school_rounded,
              suffixIcon: const Icon(
                Icons.arrow_drop_down_rounded,
                color: AppColors.textSecondary,
              ),
              onTap: () => _showSelectorDialog(
                title: 'Select School Placement',
                options: _mockSchools,
                controller: _teacherSchoolController,
              ),
              validator: (v) => v!.trim().isEmpty ? 'School is required' : null,
            ),
            const SizedBox(height: 14),
            AppTextField(
              labelText: 'Assigned Class / Grade',
              hintText: 'e.g. Primary 3',
              controller: _teacherClassController,
              validator: (v) =>
                  v!.trim().isEmpty ? 'Assigned Class is required' : null,
            ),
          ],
        );

      case UserRole.estateSecurity:
      case UserRole.schoolSecurity:
      case UserRole.eventSecurity:
        final orgLabel = _selectedOrgType == OrganizationType.estate
            ? 'Estate Name'
            : _selectedOrgType == OrganizationType.school
            ? 'School Name'
            : 'Event / Venue Name';
        final orgHint = _selectedOrgType == OrganizationType.estate
            ? 'e.g. Greenwood Heights Estate'
            : _selectedOrgType == OrganizationType.school
            ? 'e.g. Brookside International School'
            : 'e.g. Annual Tech Summit';
        return Column(
          key: const ValueKey('securityFields'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Divider(color: AppColors.border, height: 28),
            AppTextField(
              labelText: orgLabel,
              hintText: orgHint,
              controller: _securityOrgNameController,
              prefixIcon: _selectedOrgType.icon,
              validator: (v) =>
                  v!.trim().isEmpty ? '$orgLabel is required' : null,
            ),
            const SizedBox(height: 14),
            AppTextField(
              labelText: 'Security Officer Guard ID',
              hintText: 'e.g. SG-908-XYZ',
              controller: _securityGuardIdController,
              prefixIcon: Icons.badge_rounded,
              validator: (v) =>
                  v!.trim().isEmpty ? 'Guard ID is required' : null,
            ),
          ],
        );

      case UserRole.eventOrganizer:
        return Column(
          key: const ValueKey('eventOrganizerFields'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Divider(color: AppColors.border, height: 28),
            AppTextField(
              labelText: 'Organizer Name / Company',
              hintText: 'e.g. Royal Events Ltd',
              controller: _organizerNameController,
              validator: (v) =>
                  v!.trim().isEmpty ? 'Organizer details are required' : null,
            ),
            const SizedBox(height: 14),
            AppTextField(
              labelText: 'Organizer Description / Contact Details',
              hintText: 'Website, support phone number, etc.',
              controller: _organizerDetailsController,
              validator: (v) =>
                  v!.trim().isEmpty ? 'Contact details are required' : null,
            ),
          ],
        );

      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () {
            if (_currentStep == 1) {
              _goToStep1();
            } else {
              Navigator.pop(context);
            }
          },
        ),
        title: const Text('Register'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryGold.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _currentStep == 0 ? 'Step 1 of 2' : 'Step 2 of 2',
                  style: const TextStyle(
                    color: AppColors.primaryGold,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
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
            if (!didPop && _currentStep == 1) {
              _goToStep1();
            }
          },
          child: Column(
            children: [
              // Scrollable Form content
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24.0,
                    vertical: 16.0,
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: _currentStep == 0
                        ? KeyedSubtree(
                            key: const ValueKey('step1'),
                            child: _buildStep1(),
                          )
                        : KeyedSubtree(
                            key: const ValueKey('step2'),
                            child: _buildStep2(),
                          ),
                  ),
                ),
              ),

              // Bottom sticky action button
              Container(
                padding: const EdgeInsets.all(20.0),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(
                    top: BorderSide(color: AppColors.border, width: 1),
                  ),
                ),
                child: _currentStep == 0
                    ? AppButton(text: 'Continue', onPressed: _goToStep2)
                    : AppButton(
                        text: 'Complete Registration',
                        isLoading: _isLoading,
                        onPressed: _handleRegistration,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
