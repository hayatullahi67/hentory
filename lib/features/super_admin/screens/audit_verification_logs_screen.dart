import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../models/super_admin_models.dart';

class AuditVerificationLogsScreen extends StatelessWidget {
  const AuditVerificationLogsScreen({super.key});

  void _showFilterSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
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
                  'Filter Audit Logs',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),

                // Mock Filters choices
                const Text(
                  'Verification Result',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('All Logs'),
                        selected: true,
                        selectedColor: AppColors.primaryGold.withValues(alpha: 0.15),
                        labelStyle: const TextStyle(color: AppColors.primaryGold, fontWeight: FontWeight.bold),
                        side: const BorderSide(color: AppColors.primaryGold),
                        onSelected: (_) {},
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('Success Only'),
                        selected: false,
                        onSelected: (_) {},
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('Denied / Alerts'),
                        selected: false,
                        onSelected: (_) {},
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                const Text(
                  'Select Tenant Scope',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: 'All Organizations',
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'All Organizations', child: Text('All Tenants / scope')),
                    DropdownMenuItem(value: 'Estates', child: Text('Estates only')),
                    DropdownMenuItem(value: 'Schools', child: Text('Schools only')),
                    DropdownMenuItem(value: 'Events', child: Text('Events only')),
                  ],
                  onChanged: (val) {},
                ),
                const SizedBox(height: 32),

                AppButton(
                  text: 'Apply Filters',
                  onPressed: () {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Audit search filters applied.'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final adminService = SuperAdminService.instance;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text('Audit logs Terminal'),
          actions: [
            IconButton(
              icon: const Icon(Icons.filter_list_rounded),
              onPressed: () => _showFilterSheet(context),
              tooltip: 'Filter Logs',
            ),
          ],
          bottom: const TabBar(
            indicatorColor: AppColors.primaryGold,
            labelColor: AppColors.primaryGold,
            unselectedLabelColor: AppColors.textSecondary,
            labelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            tabs: [
              Tab(text: 'QR Verification Logs'),
              Tab(text: 'Platform Audit Trail'),
            ],
          ),
        ),
        body: SafeArea(
          child: AnimatedBuilder(
            animation: adminService,
            builder: (context, child) {
              // Split logs based on action keywords
              final qrVerificationLogs = adminService.logs.where((l) => 
                  l.action.toLowerCase().contains('scan') || 
                  l.action.toLowerCase().contains('verified') || 
                  l.action.toLowerCase().contains('checked in') || 
                  l.action.toLowerCase().contains('arrival') || 
                  l.action.toLowerCase().contains('release')).toList();

              final platformAuditTrail = adminService.logs.where((l) => 
                  !qrVerificationLogs.contains(l)).toList();

              return TabBarView(
                physics: const BouncingScrollPhysics(),
                children: [
                  _buildQRVerificationList(context, qrVerificationLogs),
                  _buildPlatformAuditList(context, platformAuditTrail),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildQRVerificationList(BuildContext context, List<AuditLogModel> logs) {
    if (logs.isEmpty) {
      return const Center(
        child: Text(
          'No scan logs recorded today.',
          style: TextStyle(color: AppColors.textMuted, fontSize: 13),
        ),
      );
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20.0),
      itemCount: logs.length,
      itemBuilder: (context, index) {
        final log = logs[index];
        final isSuccess = log.result == 'SUCCESS';

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            log.targetEntity,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            log.action,
                            style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    StatusBadge.custom(
                      text: log.result,
                      color: isSuccess ? AppColors.success : AppColors.error,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(color: AppColors.border, height: 1),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Verified by: ${log.who}',
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                    ),
                    Text(
                      log.timestamp,
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Location Scope: ${log.location}',
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPlatformAuditList(BuildContext context, List<AuditLogModel> logs) {
    if (logs.isEmpty) {
      return const Center(
        child: Text(
          'No platform audit actions recorded.',
          style: TextStyle(color: AppColors.textMuted, fontSize: 13),
        ),
      );
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20.0),
      itemCount: logs.length,
      itemBuilder: (context, index) {
        final log = logs[index];

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16.0),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.primaryGold.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.settings_suggest_rounded, color: AppColors.primaryGold, size: 16),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RichText(
                          text: TextSpan(
                            style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
                            children: [
                              TextSpan(
                                text: '${log.timestamp} — ',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              TextSpan(
                                text: log.who,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              TextSpan(text: ' performed ${log.action} on '),
                              TextSpan(
                                text: log.targetEntity,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        
                        // Metadata items
                        ...log.metadata.entries.map((entry) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2.0),
                            child: Row(
                              children: [
                                Text('${entry.key}: ', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                                Text(entry.value, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
