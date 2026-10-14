import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../../core/constants/enums.dart';
import '../models/event_models.dart';

class CreateEventInvitationScreen extends StatefulWidget {
  const CreateEventInvitationScreen({super.key});

  @override
  State<CreateEventInvitationScreen> createState() => _CreateEventInvitationScreenState();
}

class _CreateEventInvitationScreenState extends State<CreateEventInvitationScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _contactController = TextEditingController();
  final _tableController = TextEditingController();
  final _notesController = TextEditingController();

  int _plusOneCount = 1;
  String _selectedCategory = 'Regular';
  bool _isLoading = false;

  final List<String> _categories = ['VIP', 'Regular', 'VVIP', 'Vendor', 'Staff'];

  @override
  void initState() {
    super.initState();
    _tableController.text = 'General Seating';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _contactController.dispose();
    _tableController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _generateInvitation() {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      Future.delayed(const Duration(milliseconds: 1500), () {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });

          final activeEvent = EventService.instance.activeEvent;
          final randomSuffix = (Random().nextInt(900) + 100).toString();
          final token = 'EVT$randomSuffix';

          final newInvitation = EventGuestInvitationModel(
            id: 'inv_${DateTime.now().millisecondsSinceEpoch}',
            eventId: activeEvent.id,
            guestName: _nameController.text.trim(),
            phone: _contactController.text.trim(),
            email: _contactController.text.trim(),
            guestsAllowed: _plusOneCount,
            tableAssignment: _tableController.text.trim(),
            category: _selectedCategory,
            tokenCode: token,
            isCheckedIn: false,
            qrData: 'PASSPOINT-$token',
          );

          // Add to reactive service state
          EventService.instance.createInvitation(newInvitation);

          // Launch modal ticket preview
          _showTicketModal(newInvitation, activeEvent.title);
        }
      });
    }
  }

  void _showTicketModal(EventGuestInvitationModel invitation, String eventTitle) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      builder: (context) {
        return PopScope(
          canPop: false,
          child: SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.success,
                    size: 54,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Invitation Ticket Generated!',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),

                  PassCard(
                    title: 'Event Guest Ticket',
                    tokenCode: invitation.tokenCode,
                    status: AccountStatus.active,
                    details: {
                      'Event': eventTitle,
                      'Guest Name': invitation.guestName,
                      'Category': invitation.category,
                      'Table Row': invitation.tableAssignment,
                      'Plus-Ones': '+${invitation.guestsAllowed}',
                    },
                    onShare: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Sharing Invitation "${invitation.tokenCode}" via WhatsApp/SMS...'),
                          behavior: SnackBarBehavior.floating,
                          backgroundColor: AppColors.primaryGold,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  AppButton(
                    text: 'Done & Return',
                    onPressed: () {
                      Navigator.pop(context); // Close sheet
                      Navigator.pop(context); // Return to Dashboard
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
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
        title: const Text('New Invitation'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 20),

                      // Guest Name
                      AppTextField(
                        labelText: 'Primary Guest Full Name',
                        hintText: 'e.g. Dr. Adeleke Balogun',
                        controller: _nameController,
                        prefixIcon: Icons.person_outline_rounded,
                        validator: (v) => v!.trim().isEmpty ? 'Guest Name is required' : null,
                      ),
                      const SizedBox(height: 18),

                      // Phone / Email contact
                      AppTextField(
                        labelText: 'Guest Phone / Email Address',
                        hintText: 'e.g. adeleke@gmail.com',
                        controller: _contactController,
                        prefixIcon: Icons.contact_mail_outlined,
                        validator: (v) => v!.trim().isEmpty ? 'Contact information is required' : null,
                      ),
                      const SizedBox(height: 18),

                      // Seating table
                      AppTextField(
                        labelText: 'Assigned Table / Seating Area',
                        hintText: 'e.g. VIP Table 4',
                        controller: _tableController,
                        prefixIcon: Icons.table_restaurant_outlined,
                        validator: (v) => v!.trim().isEmpty ? 'Seating table is required' : null,
                      ),
                      const SizedBox(height: 18),

                      // Plus-one stepper counter
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Plus-One Allowed Count',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Number of accompanying invitees',
                                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                          Container(
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove, size: 16),
                                  onPressed: () {
                                    if (_plusOneCount > 0) {
                                      setState(() {
                                        _plusOneCount--;
                                      });
                                    }
                                  },
                                ),
                                Text(
                                  '$_plusOneCount',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.add, size: 16),
                                  onPressed: () {
                                    if (_plusOneCount < 8) {
                                      setState(() {
                                        _plusOneCount++;
                                      });
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Ticket Category ChoiceChips
                      const Text(
                        'Ticket / Pass Category',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: _categories.map((category) {
                          final isSelected = _selectedCategory == category;
                          return ChoiceChip(
                            label: Text(category),
                            selected: isSelected,
                            selectedColor: AppColors.primaryGold.withValues(alpha: 0.15),
                            labelStyle: TextStyle(
                              color: isSelected ? AppColors.primaryGold : AppColors.textSecondary,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                            side: BorderSide(
                              color: isSelected ? AppColors.primaryGold : AppColors.border,
                            ),
                            backgroundColor: AppColors.surface,
                            onSelected: (selected) {
                              if (selected) {
                                setState(() {
                                  _selectedCategory = category;
                                });
                              }
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 24),

                      // Special instructions
                      AppTextField(
                        labelText: 'Special Notes / Dietary / Access',
                        hintText: 'e.g. Vegan meal request, wheelchair access',
                        controller: _notesController,
                        prefixIcon: Icons.menu_open_rounded,
                      ),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ),

            // Submit Button
            Container(
              padding: const EdgeInsets.all(20.0),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(
                  top: BorderSide(color: AppColors.border, width: 1),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppButton(
                    text: 'Generate Digital Invitation',
                    isLoading: _isLoading,
                    onPressed: _generateInvitation,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
