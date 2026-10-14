import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

class EmergencyBroadcastsScreen extends StatefulWidget {
  const EmergencyBroadcastsScreen({super.key});

  @override
  State<EmergencyBroadcastsScreen> createState() => _EmergencyBroadcastsScreenState();
}

class _EmergencyBroadcastsScreenState extends State<EmergencyBroadcastsScreen> {
  final _messageController = TextEditingController();
  String _selectedCategory = 'Safety Alert';

  final List<String> _categories = ['Safety Alert', 'School Bus delay', 'Weather Warning', 'General Info'];

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  void _sendBroadcast() {
    final msg = _messageController.text.trim();
    if (msg.isNotEmpty) {
      _messageController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Broadcast "$_selectedCategory" dispatched to all parents & teachers!'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.error,
        ),
      );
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
        title: const Text('Emergency Broadcasts'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Info Banner warning
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.error.withValues(alpha: 0.15)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 24),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Emergency Broadcast Console',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.error),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Messages sent here dispatch instant push alerts to parent portals.',
                            style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              DropdownButtonFormField<String>(
                initialValue: _selectedCategory,
                decoration: const InputDecoration(labelText: 'Alert Category'),
                items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _selectedCategory = val;
                    });
                  }
                },
              ),
              const SizedBox(height: 20),

              TextField(
                controller: _messageController,
                maxLines: 6,
                maxLength: 250,
                decoration: const InputDecoration(
                  labelText: 'Alert Message Text',
                  hintText: 'e.g. School Bus route A is running 25 minutes late due to heavy traffic on Third Main bridge...',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 24),

              ElevatedButton(
                onPressed: _sendBroadcast,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error,
                  foregroundColor: Colors.white,
                ),
                child: const Text('DISPATCH ALERT', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
