import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../../core/constants/enums.dart';
import '../models/estate_models.dart';

class ResidentPassesScreen extends StatefulWidget {
  const ResidentPassesScreen({super.key});

  @override
  State<ResidentPassesScreen> createState() => _ResidentPassesScreenState();
}

class _ResidentPassesScreenState extends State<ResidentPassesScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _confirmRevoke(BuildContext context, VisitorPassModel pass) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Revoke Visitor Pass'),
          content: Text('Are you sure you want to revoke the access pass for ${pass.visitorName}?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                EstateService.instance.revokePass(pass.id);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Pass for ${pass.visitorName} revoked.'),
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: AppColors.error,
                  ),
                );
              },
              child: const Text('Revoke', style: TextStyle(color: AppColors.error)),
            ),
          ],
        );
      },
    );
  }

  void _sharePass(VisitorPassModel pass) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Sharing pass code "${pass.tokenCode}" for ${pass.visitorName}...'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primaryGold,
      ),
    );
  }

  Widget _buildPassList(List<VisitorPassModel> filteredPasses) {
    if (filteredPasses.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.search_off_rounded, color: AppColors.textMuted.withValues(alpha: 0.5), size: 48),
              const SizedBox(height: 12),
              const Text(
                'No matching visitor passes found.',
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
      itemCount: filteredPasses.length,
      itemBuilder: (context, index) {
        final pass = filteredPasses[index];
        
        return PassCard(
          title: pass.status == AccountStatus.active 
              ? 'Expected Guest' 
              : (pass.status == AccountStatus.approved ? 'Checked-In Guest' : 'Expired/Revoked'),
          tokenCode: pass.tokenCode,
          status: pass.status,
          details: {
            'Visitor': pass.visitorName,
            'Phone': pass.phone,
            'Host': pass.hostName,
            'Valid': pass.validUntil,
          },
          onShare: pass.status == AccountStatus.active ? () => _sharePass(pass) : null,
          onRevoke: pass.status == AccountStatus.active ? () => _confirmRevoke(context, pass) : null,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final estateService = EstateService.instance;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text('Manage Passes'),
          bottom: const TabBar(
            indicatorColor: AppColors.primaryGold,
            labelColor: AppColors.primaryGold,
            unselectedLabelColor: AppColors.textSecondary,
            labelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            tabs: [
              Tab(text: 'Active'),
              Tab(text: 'Checked In'),
              Tab(text: 'History'),
            ],
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              // Search input filter box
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
                    hintText: 'Search by visitor name or code...',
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

              // Tabbed Lists
              Expanded(
                child: AnimatedBuilder(
                  animation: estateService,
                  builder: (context, child) {
                    // Filter raw list by search query
                    final allFiltered = estateService.passes.where((pass) {
                      final nameMatches = pass.visitorName.toLowerCase().contains(_searchQuery);
                      final tokenMatches = pass.tokenCode.toLowerCase().contains(_searchQuery);
                      return nameMatches || tokenMatches;
                    }).toList();

                    // Split into categories
                    final activeList = allFiltered.where((p) => p.status == AccountStatus.active).toList();
                    final checkedInList = allFiltered.where((p) => p.status == AccountStatus.approved).toList();
                    final historyList = allFiltered
                        .where((p) => p.status == AccountStatus.suspended || 
                                     p.status == AccountStatus.blocked || 
                                     p.status == AccountStatus.rejected)
                        .toList();

                    return TabBarView(
                      physics: const BouncingScrollPhysics(),
                      children: [
                        _buildPassList(activeList),
                        _buildPassList(checkedInList),
                        _buildPassList(historyList),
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
