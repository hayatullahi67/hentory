import 'package:flutter/material.dart';
import '../../core/constants/enums.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import 'auth_routes.dart';

class PendingApprovalScreen extends StatefulWidget {
  final UserRole role;

  const PendingApprovalScreen({
    super.key,
    required this.role,
  });

  @override
  State<PendingApprovalScreen> createState() => _PendingApprovalScreenState();
}

class _PendingApprovalScreenState extends State<PendingApprovalScreen> {
  bool _isRefreshing = false;

  void _handleRefresh() {
    setState(() {
      _isRefreshing = true;
    });

    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) {
        setState(() {
          _isRefreshing = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Status update: Your registration is still under review.'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.pending,
          ),
        );
      }
    });
  }

  void _handleSupport() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Support ticket opened. A representative will contact you shortly.'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.textPrimary,
      ),
    );
  }

  void _handleLogout() {
    Navigator.pushNamedAndRemoveUntil(
      context,
      AuthRoutes.welcome,
      (route) => false,
    );
  }

  String _getExplanationCopy() {
    switch (widget.role) {
      case UserRole.superAdmin:
        return 'As a Super Admin, your account has direct control over the platform system settings.';
      case UserRole.estateAdmin:
        return 'Your Estate Manager registration is currently under review by our Super Admin panel. We will verify your estate contact details and capacity coordinates.';
      case UserRole.resident:
        return 'Your resident profile has been submitted to your Estate Administrator. Once approved, you will be authorized to create visitor passes, invite guests, and view estate notices.';
      case UserRole.schoolAdmin:
        return 'Your School Manager profile is pending verification by our Super Admin panel. Once approved, you will be authorized to set up class levels, register teachers, and add students.';
      case UserRole.parent:
        return 'Your parent portal link is pending approval by the School Administration. Upon approval, you will be authorized to manage pickup passes and track child attendance logs.';
      case UserRole.teacher:
        return 'Your teacher profile is pending approval by your school admin. Once verified, you will be granted access to class attendance tracking, grade details, and roster managers.';
      case UserRole.estateSecurity:
      case UserRole.schoolSecurity:
      case UserRole.eventSecurity:
        return 'Your security officer profile is pending verification by your local administrator. Once approved, you will be granted access to QR scanner authentication engines.';
      case UserRole.eventOrganizer:
        return 'Your Event Organizer account is pending review by the platform admins. Once active, you will be authorized to organize gatherings, issue digital invitations, and manage security.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final explanationText = _getExplanationCopy();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Account Status'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: AppColors.error),
            onPressed: _handleLogout,
            tooltip: 'Logout',
          ),
        ],
      ),
      body: SafeArea(
        child: PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Please log out to change accounts.'),
                  behavior: SnackBarBehavior.floating,
                  duration: Duration(seconds: 2),
                ),
              );
            }
          },
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 32),
                
                // Graphic Status Header
                Center(
                  child: Container(
                    height: 100,
                    width: 100,
                    decoration: BoxDecoration(
                      color: AppColors.pending.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Container(
                        height: 76,
                        width: 76,
                        decoration: BoxDecoration(
                          color: AppColors.pending.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.lock_clock_rounded,
                          color: AppColors.pending,
                          size: 38,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                const Text(
                  'Account Under Review',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),

                // Dynamic Explanation Block
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Text(
                        explanationText,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.5,
                          color: AppColors.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      StatusBadge.fromStatus(AccountStatus.pending),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                const Text(
                  'REGISTRATION PROGRESS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textSecondary,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 16),
                _buildStepperStep(
                  stepNumber: '1',
                  title: 'Account Registered',
                  description: 'Your login credentials have been created.',
                  status: StepStatus.completed,
                ),
                _buildStepperLine(isCompleted: true),
                _buildStepperStep(
                  stepNumber: '2',
                  title: 'Administrative Verification',
                  description: 'Organization admins are verifying details.',
                  status: StepStatus.active,
                ),
                _buildStepperLine(isCompleted: false),
                _buildStepperStep(
                  stepNumber: '3',
                  title: 'Access Activation',
                  description: 'Full portal functionality unlocked.',
                  status: StepStatus.inactive,
                ),

                const SizedBox(height: 48),

                AppButton(
                  text: 'Check Status / Refresh',
                  isLoading: _isRefreshing,
                  icon: Icons.refresh_rounded,
                  onPressed: _handleRefresh,
                ),
                const SizedBox(height: 12),
                AppButton(
                  text: 'Contact Administration Support',
                  isSecondary: true,
                  icon: Icons.support_agent_rounded,
                  onPressed: _handleSupport,
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepperStep({
    required String stepNumber,
    required String title,
    required String description,
    required StepStatus status,
  }) {
    Color indicatorColor;
    Color borderCol;
    Widget innerWidget;

    switch (status) {
      case StepStatus.completed:
        indicatorColor = AppColors.success.withValues(alpha: 0.12);
        borderCol = AppColors.success;
        innerWidget = const Icon(Icons.check_rounded, color: AppColors.success, size: 16);
        break;
      case StepStatus.active:
        indicatorColor = AppColors.pending.withValues(alpha: 0.12);
        borderCol = AppColors.pending;
        innerWidget = Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(color: AppColors.pending, shape: BoxShape.circle),
        );
        break;
      case StepStatus.inactive:
        indicatorColor = AppColors.background;
        borderCol = AppColors.border;
        innerWidget = Text(
          stepNumber,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.bold),
        );
        break;
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: indicatorColor,
            shape: BoxShape.circle,
            border: Border.all(color: borderCol, width: 1.5),
          ),
          child: Center(child: innerWidget),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: status == StepStatus.inactive ? AppColors.textSecondary : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStepperLine({required bool isCompleted}) {
    return Container(
      margin: const EdgeInsets.only(left: 13, top: 4, bottom: 4),
      width: 2,
      height: 24,
      color: isCompleted ? AppColors.success : AppColors.border,
    );
  }
}

enum StepStatus { completed, active, inactive }
