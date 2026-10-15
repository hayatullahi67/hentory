import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/auth_flow.dart';
import '../data/event_api.dart';
import '../data/event_models.dart';
import '../widgets/event_ui.dart';

/// Create an event, or edit one ([event]). Returns the saved event.
class EventFormScreen extends StatefulWidget {
  final PlannedEvent? event;

  const EventFormScreen({super.key, this.event});

  @override
  State<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends State<EventFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _titleController = TextEditingController(text: widget.event?.title ?? '');
  late final _venueController = TextEditingController(text: widget.event?.venue ?? '');
  late final _capacityController = TextEditingController(text: widget.event?.capacity.toString() ?? '');
  late String _type = widget.event?.type ?? 'wedding';
  late DateTime _startsAt = widget.event?.startsAt ??
      DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day + 7, 17);
  bool _saving = false;

  bool get _editing => widget.event != null;

  @override
  void dispose() {
    _titleController.dispose();
    _venueController.dispose();
    _capacityController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _startsAt.isBefore(DateTime.now()) ? DateTime.now() : _startsAt,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_startsAt));
    if (time == null) return;
    setState(() => _startsAt = DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      final capacity = int.parse(_capacityController.text.trim());
      final saved = _editing
          ? await EventApi.instance.updateEvent(
              widget.event!.id,
              title: _titleController.text,
              type: _type,
              startsAt: _startsAt,
              venue: _venueController.text,
              capacity: capacity,
            )
          : await EventApi.instance.createEvent(
              title: _titleController.text,
              type: _type,
              startsAt: _startsAt,
              venue: _venueController.text,
              capacity: capacity,
            );
      if (!mounted) return;
      showSuccessSnack(context, _editing ? 'Event updated.' : '${saved.title} created. Now add your guests.');
      Navigator.pop(context, saved);
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit Event' : 'New Event')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  labelText: 'Event Name',
                  hintText: 'e.g. Ola & Chioma Wedding Gala',
                  controller: _titleController,
                  prefixIcon: Icons.celebration_rounded,
                  validator: (v) => (v ?? '').trim().length < 2 ? 'Enter the event name' : null,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _type,
                  isExpanded: true,
                  dropdownColor: AppColors.surface,
                  decoration: InputDecoration(labelText: 'Kind of Event', prefixIcon: Icon(eventTypeIcon(_type), size: 20)),
                  items: eventTypes.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
                  onChanged: (value) => setState(() => _type = value ?? 'other'),
                ),
                const SizedBox(height: 14),
                AppTextField(
                  key: ValueKey(_startsAt),
                  labelText: 'Date and Time',
                  controller: TextEditingController(text: formatEventDate(_startsAt)),
                  readOnly: true,
                  prefixIcon: Icons.schedule_rounded,
                  onTap: _pickDate,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  labelText: 'Venue',
                  hintText: 'e.g. Eko Hotel, Victoria Island',
                  controller: _venueController,
                  prefixIcon: Icons.place_outlined,
                  validator: (v) => (v ?? '').trim().length < 2 ? 'Enter the venue' : null,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  labelText: 'Capacity (people)',
                  hintText: 'e.g. 300',
                  controller: _capacityController,
                  keyboardType: TextInputType.number,
                  prefixIcon: Icons.groups_rounded,
                  validator: (v) => (int.tryParse((v ?? '').trim()) ?? 0) < 1 ? 'Enter how many people the venue holds' : null,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Each invitation counts the guest plus the extra people they may bring, so you cannot invite more people than this.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 24),
                AppButton(text: _editing ? 'Save Changes' : 'Create Event', isLoading: _saving, onPressed: _submit),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
