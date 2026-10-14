import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../../core/constants/enums.dart';
import '../models/super_admin_models.dart';

class OrganizationsDirectoryScreen extends StatefulWidget {
  const OrganizationsDirectoryScreen({super.key});

  @override
  State<OrganizationsDirectoryScreen> createState() => _OrganizationsDirectoryScreenState();
}

class _OrganizationsDirectoryScreenState extends State<OrganizationsDirectoryScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showActionSheet(BuildContext context, OrganizationModel org) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) {
        final isActive = org.status == AccountStatus.active;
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
                Text(
                  org.name,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  '${org.type} Portal • Created ${org.createdAt}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),

                // Details Grid
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      _buildDetailRow('Location', org.location),
                      _buildDetailRow('Admin Representative', org.adminName),
                      _buildDetailRow('Linked Members', '${org.memberCount} members'),
                      _buildDetailRow('Current Status', org.status.name.toUpperCase()),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // Quick Admin overrides
                AppButton(
                  text: isActive ? 'Suspend Organization' : 'Reactivate Organization',
                  isSecondary: isActive,
                  onPressed: () {
                    SuperAdminService.instance.toggleOrganizationStatus(org.id);
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isActive 
                              ? '${org.name} has been suspended.' 
                              : '${org.name} has been reactivated.',
                        ),
                        behavior: SnackBarBehavior.floating,
                        backgroundColor: isActive ? AppColors.error : AppColors.success,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.border),
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text('Close Details'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        ],
      ),
    );
  }

  Widget _buildOrgList(List<OrganizationModel> orgs) {
    if (orgs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.search_off_rounded, color: AppColors.textMuted.withValues(alpha: 0.5), size: 48),
              const SizedBox(height: 12),
              const Text(
                'No matching organizations found.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
      itemCount: orgs.length,
      itemBuilder: (context, index) {
        final org = orgs[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    org.name,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
                StatusBadge.fromStatus(org.status),
              ],
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 6.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Location: ${org.location}', style: const TextStyle(fontSize: 12)),
                  const SizedBox(height: 2),
                  Text('Admin: ${org.adminName} • Members: ${org.memberCount}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
            ),
            trailing: const Icon(Icons.more_vert_rounded, color: AppColors.primaryGold),
            onTap: () => _showActionSheet(context, org),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final adminService = SuperAdminService.instance;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text('Tenant Directory'),
        ),
        body: SafeArea(
          child: Column(
            children: [
              // Search input
              Padding(
                padding: const EdgeInsets.only(top: 16.0, left: 20.0, right: 20.0, bottom: 8.0),
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) {
                    setState(() {
                      _searchQuery = val.trim().toLowerCase();
                    });
                  },
                  style: const TextStyle(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Search by tenant name, location, or status...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _searchQuery = '';
                              });
                            },
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),

              // Tabs
              const TabBar(
                indicatorColor: AppColors.primaryGold,
                labelColor: AppColors.primaryGold,
                unselectedLabelColor: AppColors.textSecondary,
                labelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                tabs: [
                  Tab(text: 'Estates'),
                  Tab(text: 'Schools'),
                  Tab(text: 'Events'),
                ],
              ),

              Expanded(
                child: AnimatedBuilder(
                  animation: adminService,
                  builder: (context, child) {
                    final allFiltered = adminService.organizations.where((org) {
                      final nameMatches = org.name.toLowerCase().contains(_searchQuery);
                      final locMatches = org.location.toLowerCase().contains(_searchQuery);
                      final statMatches = org.status.name.toLowerCase().contains(_searchQuery);
                      return nameMatches || locMatches || statMatches;
                    }).toList();

                    final estates = allFiltered.where((o) => o.type == 'Estate').toList();
                    final schools = allFiltered.where((o) => o.type == 'School').toList();
                    final events = allFiltered.where((o) => o.type == 'Event').toList();

                    return TabBarView(
                      physics: const BouncingScrollPhysics(),
                      children: [
                        _buildOrgList(estates),
                        _buildOrgList(schools),
                        _buildOrgList(events),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
