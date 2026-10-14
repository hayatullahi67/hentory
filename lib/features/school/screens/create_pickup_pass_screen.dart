import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../../core/constants/enums.dart';
import '../models/school_models.dart';

class CreatePickupPassScreen extends StatefulWidget {
  final StudentModel? selectedChild;

  const CreatePickupPassScreen({
    super.key,
    this.selectedChild,
  });

  @override
  State<CreatePickupPassScreen> createState() => _CreatePickupPassScreenState();
}

class _CreatePickupPassScreenState extends State<CreatePickupPassScreen> {
  final _formKey = GlobalKey<FormState>();

  final _collectorNameController = TextEditingController();
  final _collectorPhoneController = TextEditingController();
  final _dateController = TextEditingController();
  final _timeWindowController = TextEditingController();
  final _notesController = TextEditingController();

  late String _selectedChildId;
  String _selectedRelationship = 'Uncle';
  bool _isLoading = false;

  final List<String> _relationships = ['Uncle', 'Aunt', 'Driver', 'Grandparent', 'Sibling', 'Other'];
  late List<StudentModel> _myChildren;

  @override
  void initState() {
    super.initState();
    // Default mock child listings for Parent Ola
    _myChildren = SchoolService.instance.students.where((s) => s.parentId == 'parent1').toList();
    _selectedChildId = widget.selectedChild?.id ?? (_myChildren.isNotEmpty ? _myChildren.first.id : '');
    
    // Set default dates
    final now = DateTime.now();
    _dateController.text = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
    _timeWindowController.text = '2:30 PM - 4:30 PM';
  }

  @override
  void dispose() {
    _collectorNameController.dispose();
    _collectorPhoneController.dispose();
    _dateController.dispose();
    _timeWindowController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _generatePickupPass() {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      Future.delayed(const Duration(milliseconds: 1500), () {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });

          // Find student matching selected child
          final student = _myChildren.firstWhere((s) => s.id == _selectedChildId);
          final randomSuffix = (Random().nextInt(900) + 100).toString();
          final token = 'PKP$randomSuffix';

          final newPass = PickupPassModel(
            id: 'pkp_${DateTime.now().millisecondsSinceEpoch}',
            studentId: student.id,
            studentName: student.name,
            parentName: 'Ola Oladimeji',
            collectorName: _collectorNameController.text.trim(),
            collectorPhone: _collectorPhoneController.text.trim(),
            relationship: _selectedRelationship,
            validDate: _dateController.text,
            validTimeWindow: _timeWindowController.text,
            tokenCode: token,
            status: AccountStatus.active,
          );

          // Add to school state service
          SchoolService.instance.addPickupPass(newPass);

          // Open pass previews modal dialog
          _showPassPreviewModal(newPass);
        }
      });
    }
  }

  void _showPassPreviewModal(PickupPassModel pass) {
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
                    Icons.verified_rounded,
                    color: AppColors.success,
                    size: 54,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Pickup Pass Authorized!',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  
                  PassCard(
                    title: 'Student Pickup Pass',
                    tokenCode: pass.tokenCode,
                    status: pass.status,
                    details: {
                      'Student': pass.studentName,
                      'Collector': pass.collectorName,
                      'Relationship': pass.relationship,
                      'Phone': pass.collectorPhone,
                      'Window': '${pass.validDate} • ${pass.validTimeWindow}',
                    },
                    onShare: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Sharing Pickup Pass "${pass.tokenCode}" via WhatsApp/SMS...'),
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
        title: const Text('Authorize Pickup'),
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
                      
                      // Child Selector
                      const Text(
                        'Select Child',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedChildId,
                        disabledHint: widget.selectedChild != null 
                            ? Text(widget.selectedChild!.name) 
                            : null,
                        decoration: const InputDecoration(
                          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        ),
                        items: _myChildren.map((child) {
                          return DropdownMenuItem(
                            value: child.id,
                            child: Text(child.name),
                          );
                        }).toList(),
                        onChanged: widget.selectedChild != null 
                            ? null // Lock if pre-selected
                            : (val) {
                                if (val != null) {
                                  setState(() {
                                    _selectedChildId = val;
                                  });
                                }
                              },
                      ),
                      const SizedBox(height: 18),

                      // Collector Full Name
                      AppTextField(
                        labelText: 'Collector Full Name',
                        hintText: 'e.g. Uncle John Doe',
                        controller: _collectorNameController,
                        prefixIcon: Icons.badge_outlined,
                        validator: (v) => v!.trim().isEmpty ? 'Collector Name is required' : null,
                      ),
                      const SizedBox(height: 18),

                      // Collector Phone
                      AppTextField(
                        labelText: 'Collector Phone Number',
                        hintText: 'e.g. +234 803 ...',
                        controller: _collectorPhoneController,
                        keyboardType: TextInputType.phone,
                        prefixIcon: Icons.phone_android_rounded,
                        validator: (v) => v!.trim().isEmpty ? 'Collector Phone number is required' : null,
                      ),
                      const SizedBox(height: 18),

                      // Relationship Dropdown
                      const Text(
                        'Relationship to Child',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedRelationship,
                        decoration: const InputDecoration(
                          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        ),
                        items: _relationships.map((rel) {
                          return DropdownMenuItem(
                            value: rel,
                            child: Text(rel),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _selectedRelationship = val;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 18),

                      // Date & Time Window
                      Row(
                        children: [
                          Expanded(
                            child: AppTextField(
                              labelText: 'Pickup Date',
                              controller: _dateController,
                              readOnly: true,
                              prefixIcon: Icons.calendar_today_rounded,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: AppTextField(
                              labelText: 'Valid Time Window',
                              controller: _timeWindowController,
                              prefixIcon: Icons.access_time_rounded,
                              validator: (v) => v!.trim().isEmpty ? 'Time window is required' : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Special Notes
                      AppTextField(
                        labelText: 'Special Instructions / Notes (Optional)',
                        hintText: 'e.g. Please release after extracurricular chess class.',
                        controller: _notesController,
                        prefixIcon: Icons.chat_bubble_outline_rounded,
                      ),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ),

            // Bottom Sticky CTA Generate button
            Container(
              padding: const EdgeInsets.all(20.0),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(
                  top: BorderSide(
                    color: AppColors.border,
                    width: 1,
                  ),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppButton(
                    text: 'Generate Pickup Pass',
                    isLoading: _isLoading,
                    onPressed: _generatePickupPass,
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
