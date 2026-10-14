import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../models/estate_models.dart';

class EntryExitLogsScreen extends StatefulWidget {
  const EntryExitLogsScreen({super.key});

  @override
  State<EntryExitLogsScreen> createState() => _EntryExitLogsScreenState();
}

class _SecurityLogsFilterSheet extends StatelessWidget {
  final String currentActionType;
  final ValueChanged<String> onActionTypeSelected;

  const _SecurityLogsFilterSheet({
    required this.currentActionType,
    required this.onActionTypeSelected,
  });

  @override
  Widget build(BuildContext context) {
    final filters = ['All', 'Exit', 'Check In', 'Resident Activated'];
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
              'Filter Security Logs',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ...filters.map((filter) {
              final isSelected = currentActionType == filter;
              return ListTile(
                title: Text(filter, style: const TextStyle(fontSize: 14)),
                trailing: isSelected ? const Icon(Icons.check_circle_rounded, color: AppColors.primaryGold) : null,
                onTap: () {
                  onActionTypeSelected(filter);
                  Navigator.pop(context);
                },
              );
            }),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _EntryExitLogsScreenState extends State<EntryExitLogsScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedActionFilter = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      builder: (context) {
        return _SecurityLogsFilterSheet(
          currentActionType: _selectedActionFilter,
          onActionTypeSelected: (action) {
            setState(() {
              _selectedActionFilter = action;
            });
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final estateService = EstateService.instance;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Access & Guard Audit Logs'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list_rounded),
            onPressed: _showFilterSheet,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search Input
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: TextField(
                controller: _searchController,
                onChanged: (val) {
                  setState(() {
                    _searchQuery = val.trim().toLowerCase();
                  });
                },
                style: const TextStyle(fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Search logs by visitor or host name...',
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

            if (_selectedActionFilter != 'All')
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Row(
                  children: [
                    InputChip(
                      label: Text('Category: $_selectedActionFilter'),
                      onDeleted: () {
                        setState(() {
                          _selectedActionFilter = 'All';
                        });
                      },
                    ),
                  ],
                ),
              ),

            // Logs stream list
            Expanded(
              child: AnimatedBuilder(
                animation: estateService,
                builder: (context, child) {
                  final filtered = estateService.logs.where((log) {
                    final queryMatches = log.visitorName.toLowerCase().contains(_searchQuery) ||
                        log.hostName.toLowerCase().contains(_searchQuery);
                    
                    final actionMatches = _selectedActionFilter == 'All' ||
                        log.actionType.toLowerCase() == _selectedActionFilter.toLowerCase();

                    return queryMatches && actionMatches;
                  }).toList();

                  if (filtered.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.search_off_rounded, color: AppColors.textMuted.withValues(alpha: 0.5), size: 48),
                            const SizedBox(height: 12),
                            const Text(
                              'No gate records match the criteria.',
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
                    padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final log = filtered[index];
                      final isExit = log.actionType == 'Exit';
                      final isActivation = log.actionType.toLowerCase().contains('activated');

                      IconData iconData = Icons.login_rounded;
                      Color iconColor = AppColors.success;
                      if (isExit) {
                        iconData = Icons.logout_rounded;
                        iconColor = AppColors.error;
                      } else if (isActivation) {
                        iconData = Icons.verified_user_rounded;
                        iconColor = AppColors.primaryGold;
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
                              child: Icon(
                                iconData,
                                color: iconColor,
                                size: 16,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  RichText(
                                    text: TextSpan(
                                      style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
                                      children: [
                                        TextSpan(
                                          text: '${log.time} — ',
                                          style: const TextStyle(fontWeight: FontWeight.bold),
                                        ),
                                        TextSpan(
                                          text: log.visitorName,
                                          style: const TextStyle(fontWeight: FontWeight.bold),
                                        ),
                                        TextSpan(text: isActivation ? ' approved (Host: ' : isExit ? ' checked out (Host: ' : ' checked in (Host: '),
                                        TextSpan(
                                          text: log.hostName,
                                          style: const TextStyle(fontWeight: FontWeight.bold),
                                        ),
                                        const TextSpan(text: ')'),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Terminal Supervisor: ${log.securityOfficer}',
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
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
