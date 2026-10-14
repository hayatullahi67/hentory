import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

class SecurityRosterScreen extends StatefulWidget {
  const SecurityRosterScreen({super.key});

  @override
  State<SecurityRosterScreen> createState() => _SecurityRosterScreenState();
}

class _SecurityRosterScreenState extends State<SecurityRosterScreen> {
  final List<Map<String, String>> _officers = [
    {'id': 'g1', 'name': 'Officer Mike Johnson', 'shift': 'Day Shift (A)', 'status': 'On Duty', 'gate': 'Main Gate A'},
    {'id': 'g2', 'name': 'Officer Sarah Connor', 'shift': 'Night Shift (B)', 'status': 'Off Duty', 'gate': 'Back Gate B'},
    {'id': 'g3', 'name': 'Officer Steve Rogers', 'shift': 'Day Shift (A)', 'status': 'On Duty', 'gate': 'Main Gate A'},
    {'id': 'g4', 'name': 'Officer Tony Stark', 'shift': 'Night Shift (B)', 'status': 'Off Duty', 'gate': 'East Wing gate'},
  ];

  void _showAddGuardDialog() {
    final nameController = TextEditingController();
    final gateController = TextEditingController(text: 'Main Gate A');
    String selectedShift = 'Day Shift (A)';

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Register Security Guard'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Officer Full Name',
                    hintText: 'e.g. Mike Johnson',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: 'Day Shift (A)',
                  decoration: const InputDecoration(labelText: 'Assigned Shift'),
                  items: const [
                    DropdownMenuItem(value: 'Day Shift (A)', child: Text('Day Shift (A)')),
                    DropdownMenuItem(value: 'Night Shift (B)', child: Text('Night Shift (B)')),
                  ],
                  onChanged: (val) {
                    if (val != null) selectedShift = val;
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: gateController,
                  decoration: const InputDecoration(
                    labelText: 'Assigned Gate / Post',
                    hintText: 'e.g. Main Gate A',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                final name = nameController.text.trim();
                if (name.isNotEmpty) {
                  setState(() {
                    _officers.add({
                      'id': 'g_${DateTime.now().millisecondsSinceEpoch}',
                      'name': name,
                      'shift': selectedShift,
                      'status': 'Off Duty',
                      'gate': gateController.text.trim(),
                    });
                  });
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Security Guard registered successfully.'),
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: AppColors.success,
                    ),
                  );
                }
              },
              child: const Text('Register'),
            ),
          ],
        );
      },
    );
  }

  void _toggleDutyStatus(int index) {
    setState(() {
      final current = _officers[index]['status'];
      _officers[index]['status'] = current == 'On Duty' ? 'Off Duty' : 'On Duty';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${_officers[index]['name']} duty status changed.'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 1),
      ),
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
        title: const Text('Security Roster'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Shift summary header banner
            Container(
              margin: const EdgeInsets.all(20),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primaryGold.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.15)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.security_rounded, color: AppColors.primaryGold, size: 24),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Active Patrol Status',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Currently: ${_officers.where((o) => o['status'] == 'On Duty').length} guards active on post.',
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'GUARDS ROSTER',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
                ),
              ),
            ),
            const SizedBox(height: 8),

            Expanded(
              child: ListView.builder(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                itemCount: _officers.length,
                itemBuilder: (context, index) {
                  final officer = _officers[index];
                  final isOnDuty = officer['status'] == 'On Duty';

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  officer['name'] ?? '',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Shift: ${officer['shift']} • Post: ${officer['gate']}',
                                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () => _toggleDutyStatus(index),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isOnDuty 
                                  ? AppColors.success.withValues(alpha: 0.1) 
                                  : AppColors.border.withValues(alpha: 0.3),
                              foregroundColor: isOnDuty ? AppColors.success : AppColors.textSecondary,
                              elevation: 0,
                              minimumSize: const Size(90, 36),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                            ),
                            child: Text(
                              isOnDuty ? 'On Duty' : 'Off Duty',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddGuardDialog,
        backgroundColor: AppColors.primaryGold,
        child: const Icon(Icons.person_add_alt_1_rounded, color: Colors.white),
      ),
    );
  }
}
