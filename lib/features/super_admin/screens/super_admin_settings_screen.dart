import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';

class SuperAdminSettingsScreen extends StatefulWidget {
  const SuperAdminSettingsScreen({super.key});

  @override
  State<SuperAdminSettingsScreen> createState() =>
      _SuperAdminSettingsScreenState();
}

class _SuperAdminSettingsScreenState extends State<SuperAdminSettingsScreen> {
  bool _isMfaEnabled = true;
  bool _smsAlerts = true;
  bool _pushNotifications = true;
  bool _securityAlerts = true;
  String _selectedQrExpiry = '15 Minutes';

  final List<String> _qrExpiryOptions = [
    '5 Minutes',
    '15 Minutes',
    '30 Minutes',
    '60 Minutes',
  ];

  void _exportAuditLogs() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Audit logs database successfully exported to CSV format.',
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.success,
      ),
    );
  }

  void _clearMetricsCache() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Clear System Cache'),
          content: const Text(
            'Are you sure you want to clear system metric caches? This action does not impact database records.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('System metric cache cleared successfully.'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              child: const Text(
                'Clear',
                style: TextStyle(color: AppColors.error),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('System Configurations'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),

              // 1. Platform Security Options
              const Text(
                'PLATFORM & SECURITY SETTINGS',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 12),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      // QR validity expiration Dropdown
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'QR Pass Expiration',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Validity window for guest tokens',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          DropdownButton<String>(
                            value: _selectedQrExpiry,
                            icon: const Icon(
                              Icons.arrow_drop_down,
                              color: AppColors.primaryGold,
                            ),
                            underline: const SizedBox(),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: AppColors.primaryGold,
                            ),
                            items: _qrExpiryOptions.map((v) {
                              return DropdownMenuItem(value: v, child: Text(v));
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _selectedQrExpiry = val;
                                });
                              }
                            },
                          ),
                        ],
                      ),
                      const Divider(color: AppColors.border, height: 24),

                      // MFA switch
                      SwitchListTile(
                        title: const Text(
                          'Multi-Factor Auth (MFA)',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: const Text(
                          'Force MFA validation on administrator logins',
                          style: TextStyle(fontSize: 11),
                        ),
                        value: _isMfaEnabled,
                        activeThumbColor: AppColors.success,
                        activeTrackColor: AppColors.success.withValues(
                          alpha: 0.3,
                        ),
                        contentPadding: EdgeInsets.zero,
                        onChanged: (val) {
                          setState(() {
                            _isMfaEnabled = val;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // 2. Notification Engine Switches
              const Text(
                'NOTIFICATION ENGINE CAPABILITIES',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8.0,
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text(
                          'SMS Gate alerts',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        value: _smsAlerts,
                        activeThumbColor: AppColors.primaryGold,
                        activeTrackColor: AppColors.primaryGold.withValues(
                          alpha: 0.3,
                        ),
                        contentPadding: EdgeInsets.zero,
                        onChanged: (val) => setState(() => _smsAlerts = val),
                      ),
                      const Divider(color: AppColors.border, height: 8),
                      SwitchListTile(
                        title: const Text(
                          'Push alerts',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        value: _pushNotifications,
                        activeThumbColor: AppColors.primaryGold,
                        activeTrackColor: AppColors.primaryGold.withValues(
                          alpha: 0.3,
                        ),
                        contentPadding: EdgeInsets.zero,
                        onChanged: (val) =>
                            setState(() => _pushNotifications = val),
                      ),
                      const Divider(color: AppColors.border, height: 8),
                      SwitchListTile(
                        title: const Text(
                          'Emergency alerts',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        value: _securityAlerts,
                        activeThumbColor: AppColors.error,
                        activeTrackColor: AppColors.error.withValues(
                          alpha: 0.3,
                        ),
                        contentPadding: EdgeInsets.zero,
                        onChanged: (val) =>
                            setState(() => _securityAlerts = val),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // 3. Platform Role Matrix preview
              const Text(
                'ROLE PERMISSIONS MATRIX PREVIEW',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 8,
                  horizontal: 16,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    _buildPermissionRow(
                      'Super Admin',
                      'Full control & metrics panel overrides',
                    ),
                    _buildPermissionRow(
                      'Estate Manager',
                      'Organization parameters config',
                    ),
                    _buildPermissionRow(
                      'Resident',
                      'Generates single-entry passes',
                    ),
                    _buildPermissionRow(
                      'School Manager',
                      'Roster setup & classroom placements',
                    ),
                    _buildPermissionRow('Teacher', 'Manual check-in overrides'),
                    _buildPermissionRow(
                      'Parent',
                      'Pickup delegation pass generation',
                    ),
                    _buildPermissionRow(
                      'Security Guard',
                      'QR codes validations at gates',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // 4. System Maintenance CTAs
              const Text(
                'SYSTEM MAINTENANCE OPERATIONS',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 12),
              AppButton(
                text: 'Export Full Audit Database',
                icon: Icons.download_rounded,
                onPressed: _exportAuditLogs,
              ),
              const SizedBox(height: 12),
              AppButton(
                text: 'Clean Cached System Metrics',
                isSecondary: true,
                icon: Icons.cleaning_services_rounded,
                onPressed: _clearMetricsCache,
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPermissionRow(String role, String accessLevel) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primaryGold.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              role,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryGold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              accessLevel,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
