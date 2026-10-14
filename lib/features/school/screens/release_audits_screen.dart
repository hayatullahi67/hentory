import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../models/school_models.dart';

class ReleaseAuditsScreen extends StatelessWidget {
  const ReleaseAuditsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final schoolService = SchoolService.instance;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text('Release & Entry Audits'),
          bottom: const TabBar(
            indicatorColor: AppColors.primaryGold,
            labelColor: AppColors.primaryGold,
            unselectedLabelColor: AppColors.textSecondary,
            labelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            tabs: [
              Tab(text: 'General Activity Logs'),
              Tab(text: 'Release Passes'),
            ],
          ),
        ),
        body: SafeArea(
          child: AnimatedBuilder(
            animation: schoolService,
            builder: (context, child) {
              final logs = schoolService.gateLogs;
              final passes = schoolService.pickupPasses;

              return TabBarView(
                physics: const BouncingScrollPhysics(),
                children: [
                  // Tab 1: General Logs
                  _buildLogsList(logs),

                  // Tab 2: Release Passes
                  _buildPassesList(passes),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildLogsList(List<Map<String, String>> logs) {
    if (logs.isEmpty) {
      return const Center(
        child: Text('No gate activity logs recorded.', style: TextStyle(color: AppColors.textMuted)),
      );
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20.0),
      itemCount: logs.length,
      itemBuilder: (context, index) {
        final log = logs[index];
        final type = log['type'] ?? 'arrival';
        
        IconData iconData = Icons.login_rounded;
        Color iconColor = AppColors.success;
        
        if (type == 'release') {
          iconData = Icons.logout_rounded;
          iconColor = AppColors.primaryGold;
        } else if (type == 'absence') {
          iconData = Icons.cancel_outlined;
          iconColor = AppColors.error;
        } else if (type == 'activation') {
          iconData = Icons.verified_user_rounded;
          iconColor = AppColors.success;
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(iconData, color: iconColor, size: 16),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      log['log'] ?? '',
                      style: const TextStyle(fontSize: 13, color: AppColors.textPrimary, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Time: ${log['time']}',
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPassesList(List<PickupPassModel> passes) {
    if (passes.isEmpty) {
      return const Center(
        child: Text('No active pickup authorizations.', style: TextStyle(color: AppColors.textMuted)),
      );
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20.0),
      itemCount: passes.length,
      itemBuilder: (context, index) {
        final pass = passes[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(14.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Student: ${pass.studentName}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primaryGold.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        pass.tokenCode,
                        style: const TextStyle(color: AppColors.primaryGold, fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Collector: ${pass.collectorName} (${pass.relationship})',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                ),
                Text(
                  'Parent: ${pass.parentName} • Contact: ${pass.collectorPhone}',
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                ),
                const Divider(height: 16),
                Text(
                  'Validity: ${pass.validDate} (${pass.validTimeWindow})',
                  style: const TextStyle(color: AppColors.primaryGold, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
