import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../../core/constants/enums.dart';


import '../../../core/services/account_service.dart';
import 'auth_routes.dart';

class LoginScreen extends StatefulWidget {
  final bool isAddingAccount;

  const LoginScreen({super.key, this.isAddingAccount = false});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  
  bool _rememberMe = false;
  bool _isLoading = false;
  UserRole _selectedRole = UserRole.superAdmin; // Default sensible test role

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleLogin() {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      // Simulate a network authentication call
      Future.delayed(const Duration(milliseconds: 900), () {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });

          final email = _identifierController.text.trim();
          final displayName = email.contains('@')
              ? email.split('@').first.replaceAll('.', ' ')
              : email;
          final capitalizedName = displayName.isNotEmpty
              ? displayName[0].toUpperCase() + displayName.substring(1)
              : 'User';

          String orgName;
          switch (getOrganizationTypeForRole(_selectedRole)) {
            case OrganizationType.estate:
              orgName = 'Emerald Court Estate';
              break;
            case OrganizationType.school:
              orgName = 'Apex Academy';
              break;
            case OrganizationType.event:
              orgName = 'Lagos Tech Summit 2026';
              break;
          }

          // Register this logged-in session on this device
          AccountService.instance.addOrUpdateAccount(
            AccountSession(
              id: 'acc_${_selectedRole.name}_${DateTime.now().millisecondsSinceEpoch}',
              fullName: capitalizedName.isNotEmpty ? capitalizedName : _selectedRole.title,
              email: email.isNotEmpty ? email : '${_selectedRole.name}@passpoint.com',
              role: _selectedRole,
              organizationName: orgName,
              detail: '${_selectedRole.title} Profile',
              avatarColor: AppColors.primaryGold,
              lastActive: DateTime.now(),
            ),
          );
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                widget.isAddingAccount
                    ? 'Account added! Switched to ${_selectedRole.title}...'
                    : 'Login Success! Routing to ${_selectedRole.title}...',
              ),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
            ),
          );

          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => getDashboardForRole(_selectedRole)),
            (route) => false,
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Account Login'),
      ),
      body: SafeArea(
        child: PopScope(
          canPop: true,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 24),
                  
                  // Greeting Title
                  const Text(
                    'Welcome Back',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Enter your credentials to access your portal',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 36),

                  // User Identifier Input
                  AppTextField(
                    labelText: 'Email Address or Phone Number',
                    hintText: 'e.g. name@domain.com or +234...',
                    controller: _identifierController,
                    keyboardType: TextInputType.emailAddress,
                    prefixIcon: Icons.person_rounded,
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Please enter your email or phone number';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),

                  // Password Input
                  AppTextField(
                    labelText: 'Password',
                    hintText: 'Enter your password',
                    controller: _passwordController,
                    isPassword: true,
                    textInputAction: TextInputAction.done,
                    prefixIcon: Icons.lock_outline_rounded,
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Please enter your password';
                      }
                      if (val.length < 6) {
                        return 'Password must be at least 6 characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Remember Me & Forgot Password Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Remember Me
                      InkWell(
                        onTap: () {
                          setState(() {
                            _rememberMe = !_rememberMe;
                          });
                        },
                        borderRadius: BorderRadius.circular(6),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4.0),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                                SizedBox(
                                width: 24,
                                height: 24,
                                child: Checkbox(
                                  value: _rememberMe,
                                  activeColor: AppColors.brandRed,
                                  checkColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  onChanged: (val) {
                                    setState(() {
                                      _rememberMe = val ?? false;
                                    });
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Remember Me',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Forgot Password Link
                      GestureDetector(
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Forgot Password request triggered (Mocked).'),
                              behavior: SnackBarBehavior.floating,
                              backgroundColor: AppColors.brandRed,
                            ),
                          );
                        },
                        child: const Text(
                          'Forgot Password?',
                          style: TextStyle(
                            color: AppColors.brandRed,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Select Role for Testing / Demo Dropdown
                  const Text(
                    'Select Role for Testing / Demo',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<UserRole>(
                        value: _selectedRole,
                        dropdownColor: AppColors.surfaceElevated,
                        isExpanded: true,
                        icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textSecondary),
                        items: UserRole.values.map((role) {
                          String label;
                          switch (role) {
                            case UserRole.superAdmin:
                              label = 'Super Admin';
                              break;
                            case UserRole.estateAdmin:
                              label = 'Estate Admin';
                              break;
                            case UserRole.resident:
                              label = 'Resident';
                              break;
                            case UserRole.estateSecurity:
                              label = 'Estate Security';
                              break;
                            case UserRole.schoolAdmin:
                              label = 'School Admin';
                              break;
                            case UserRole.parent:
                              label = 'Parent';
                              break;
                            case UserRole.teacher:
                              label = 'Teacher';
                              break;
                            case UserRole.schoolSecurity:
                              label = 'School Security';
                              break;
                            case UserRole.eventOrganizer:
                              label = 'Event Organizer / Admin';
                              break;
                            case UserRole.eventSecurity:
                              label = 'Event Security';
                              break;
                          }
                          return DropdownMenuItem(
                            value: role,
                            child: Text(
                              label,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _selectedRole = val;
                            });
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 36),

                  // Login Trigger
                  AppButton(
                    text: 'Sign In',
                    isLoading: _isLoading,
                    onPressed: _handleLogin,
                  ),
                  const SizedBox(height: 24),

                  // Bottom Onboarding switch
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        "Don't have an account? ",
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                      ),
                      GestureDetector(
                        onTap: () {
                          // Pop back to welcome screen
                          Navigator.popUntil(context, (route) => route.isFirst);
                        },
                        child: const Text(
                          'Register now',
                          style: TextStyle(
                            color: AppColors.brandRed,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
