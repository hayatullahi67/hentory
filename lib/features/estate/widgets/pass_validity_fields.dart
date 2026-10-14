import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../models/estate_models.dart';

/// The day and time window a visitor code is allowed to work at the gate.
class PassValidity {
  final DateTime date;
  final TimeOfDay from;
  final TimeOfDay to;

  const PassValidity({required this.date, required this.from, required this.to});

  /// Starts at the current hour and runs for six hours, capped at midnight.
  factory PassValidity.defaultFor(DateTime now) {
    final endHour = now.hour + 6;
    return PassValidity(
      date: DateTime(now.year, now.month, now.day),
      from: TimeOfDay(hour: now.hour, minute: 0),
      to: endHour > 23
          ? const TimeOfDay(hour: 23, minute: 59)
          : TimeOfDay(hour: endHour, minute: 0),
    );
  }

  DateTime get validFrom => DateTime(date.year, date.month, date.day, from.hour, from.minute);
  DateTime get validTo => DateTime(date.year, date.month, date.day, to.hour, to.minute);

  String? validate(DateTime now) {
    if (!validTo.isAfter(validFrom)) return 'Must be later than the start time';
    if (!validTo.isAfter(now)) return 'This time has already passed';
    return null;
  }

  PassValidity copyWith({DateTime? date, TimeOfDay? from, TimeOfDay? to}) {
    return PassValidity(
      date: date ?? this.date,
      from: from ?? this.from,
      to: to ?? this.to,
    );
  }
}

/// Date picker followed by the "Valid From" / "Valid Until" time pickers.
class PassValidityFields extends StatefulWidget {
  final PassValidity initialValue;
  final ValueChanged<PassValidity> onChanged;
  final String dateLabel;

  const PassValidityFields({
    super.key,
    required this.initialValue,
    required this.onChanged,
    this.dateLabel = 'Visit Date',
  });

  @override
  State<PassValidityFields> createState() => _PassValidityFieldsState();
}

class _PassValidityFieldsState extends State<PassValidityFields> {
  late PassValidity _value;
  final _dateController = TextEditingController();
  final _fromController = TextEditingController();
  final _toController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _value = widget.initialValue;
    _syncControllers();
  }

  @override
  void dispose() {
    _dateController.dispose();
    _fromController.dispose();
    _toController.dispose();
    super.dispose();
  }

  void _syncControllers() {
    _dateController.text = formatPassDate(_value.date);
    _fromController.text = formatPassTime(_value.validFrom);
    _toController.text = formatPassTime(_value.validTo);
  }

  void _update(PassValidity value) {
    setState(() {
      _value = value;
      _syncControllers();
    });
    widget.onChanged(value);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _value.date,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 30)),
    );
    if (picked != null) _update(_value.copyWith(date: picked));
  }

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _value.from : _value.to,
      helpText: isStart ? 'CODE WORKS FROM' : 'CODE EXPIRES AT',
    );
    if (picked == null) return;
    _update(isStart ? _value.copyWith(from: picked) : _value.copyWith(to: picked));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          labelText: widget.dateLabel,
          hintText: 'YYYY-MM-DD',
          controller: _dateController,
          prefixIcon: Icons.calendar_today_rounded,
          readOnly: true,
          onTap: _pickDate,
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: AppTextField(
                labelText: 'Valid From',
                controller: _fromController,
                prefixIcon: Icons.schedule_rounded,
                readOnly: true,
                onTap: () => _pickTime(isStart: true),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppTextField(
                labelText: 'Valid Until',
                controller: _toController,
                prefixIcon: Icons.timer_off_outlined,
                readOnly: true,
                onTap: () => _pickTime(isStart: false),
                validator: (_) => _value.validate(DateTime.now()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'The code only works at the gate within this time window.',
          style: TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
      ],
    );
  }
}
