import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../../core/constants/enums.dart';
import '../models/event_models.dart';

class CreateEventScreen extends StatefulWidget {
  const CreateEventScreen({super.key});

  @override
  State<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends State<CreateEventScreen> {
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _dateController = TextEditingController();
  final _timeController = TextEditingController();
  final _venueController = TextEditingController();
  final _capacityController = TextEditingController();

  String _selectedType = 'Wedding';
  bool _isLoading = false;

  final List<String> _eventTypes = ['Wedding', 'Conference', 'Concert', 'Private Party', 'Corporate Gala'];

  @override
  void initState() {
    super.initState();
    // Pre-populate with today default date
    final now = DateTime.now();
    _dateController.text = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
    _timeController.text = "${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} PM";
    _capacityController.text = '250';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _dateController.dispose();
    _timeController.dispose();
    _venueController.dispose();
    _capacityController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _dateController.text = "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
      });
    }
  }

  void _publishEvent() {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      Future.delayed(const Duration(milliseconds: 1200), () {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });

          final newEvent = EventModel(
            id: 'e_${DateTime.now().millisecondsSinceEpoch}',
            title: _titleController.text.trim(),
            type: _selectedType,
            date: _dateController.text,
            venue: _venueController.text.trim(),
            totalCapacity: int.parse(_capacityController.text.trim()),
            checkedInCount: 0,
            status: AccountStatus.active,
          );

          // Add to state notifier
          EventService.instance.createEvent(newEvent);

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('"${newEvent.title}" published successfully!'),
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppColors.success,
            ),
          );

          Navigator.pop(context); // Close screen
        }
      });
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
        title: const Text('Create Event'),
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

                      // Event Name
                      AppTextField(
                        labelText: 'Event Name',
                        hintText: 'e.g. Annual Developers Awards',
                        controller: _titleController,
                        prefixIcon: Icons.title_rounded,
                        validator: (v) => v!.trim().isEmpty ? 'Event Name is required' : null,
                      ),
                      const SizedBox(height: 18),

                      // Event Type
                      const Text(
                        'Event Category / Type',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedType,
                        decoration: const InputDecoration(
                          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        ),
                        items: _eventTypes.map((t) {
                          return DropdownMenuItem(value: t, child: Text(t));
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _selectedType = val;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 18),

                      // Date & Time
                      Row(
                        children: [
                          Expanded(
                            child: AppTextField(
                              labelText: 'Event Date',
                              controller: _dateController,
                              readOnly: true,
                              prefixIcon: Icons.calendar_today_rounded,
                              onTap: _selectDate,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: AppTextField(
                              labelText: 'Start Time',
                              controller: _timeController,
                              prefixIcon: Icons.access_time_rounded,
                              validator: (v) => v!.trim().isEmpty ? 'Time window is required' : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Venue Location
                      AppTextField(
                        labelText: 'Venue Address',
                        hintText: 'e.g. Grand Hall, Eko Hotels',
                        controller: _venueController,
                        prefixIcon: Icons.location_on_outlined,
                        validator: (v) => v!.trim().isEmpty ? 'Venue address is required' : null,
                      ),
                      const SizedBox(height: 18),

                      // Expected capacity
                      AppTextField(
                        labelText: 'Expected Capacity (Guest Limit)',
                        hintText: 'e.g. 350',
                        controller: _capacityController,
                        keyboardType: TextInputType.number,
                        prefixIcon: Icons.people_outline_rounded,
                        validator: (v) {
                          if (v!.trim().isEmpty) return 'Capacity is required';
                          if (int.tryParse(v) == null) return 'Enter a valid number';
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),

                      // Banner cover placeholder
                      const Text(
                        'Event Cover Banner',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 120,
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.image_outlined, color: AppColors.textMuted, size: 28),
                              SizedBox(height: 6),
                              Text(
                                'Default Theme Banner Selected',
                                style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ),

            // Publish Button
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
                    text: 'Publish & Launch Event',
                    isLoading: _isLoading,
                    onPressed: _publishEvent,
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
