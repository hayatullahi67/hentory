import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/auth_flow.dart';
import '../data/school_api.dart';
import '../data/school_models.dart';
import '../screens/student_detail_screen.dart';
import 'school_ui.dart';

/// Attendance register & historical log for one class by date.
///
/// - On today's date: teachers and school admins can mark Present / Late / Absent
///   and save changes.
/// - On any past date: displays the full read-only attendance log (status,
///   check-in time, and check-out time) for that class.
///
/// A teacher gets their own class ([classId] null); the admin passes the class.
class AttendanceMarker extends StatefulWidget {
  final int? classId;

  const AttendanceMarker({super.key, this.classId});

  @override
  State<AttendanceMarker> createState() => AttendanceMarkerState();
}

class AttendanceMarkerState extends State<AttendanceMarker> {
  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  DateTime _selectedDate = _today();
  ClassRoster? _roster;
  Object? _error;
  bool _loading = true;
  final Map<int, String> _changes = {};
  bool _saving = false;

  bool get _isToday => schoolDay(_selectedDate) == schoolDay(DateTime.now());

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void didUpdateWidget(covariant AttendanceMarker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.classId != widget.classId) {
      reload();
    }
  }

  Future<void> reload() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final roster = await SchoolApi.instance.roster(
        classId: widget.classId,
        date: schoolDay(_selectedDate),
      );
      if (mounted) {
        setState(() {
          _roster = roster;
          _error = null;
          _loading = false;
          _changes.clear();
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error;
          _loading = false;
        });
      }
    }
  }

  void _setDate(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    final today = _today();
    if (normalized.isAfter(today)) return;
    if (schoolDay(normalized) == schoolDay(_selectedDate)) return;
    setState(() {
      _selectedDate = normalized;
      _changes.clear();
    });
    reload();
  }

  Future<void> _pickDate() async {
    final today = _today();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(today.year - 5, 1, 1),
      lastDate: today,
    );
    if (picked != null && mounted) _setDate(picked);
  }

  String _formatDateLabel(DateTime d) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final dateText = '${d.day} ${months[d.month - 1]} ${d.year}';
    return _isToday ? 'Today • $dateText' : dateText;
  }

  String _statusOf(RosterEntry entry) => _changes[entry.studentId] ?? entry.day.status;

  void _markAll(String status) {
    final roster = _roster;
    if (roster == null || !_isToday) return;
    setState(() {
      for (final entry in roster.entries) {
        if (entry.day.status == 'not_marked' && !_changes.containsKey(entry.studentId)) {
          _changes[entry.studentId] = status;
        }
      }
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final marked = await SchoolApi.instance.markAttendance(Map.of(_changes));
      if (!mounted) return;
      showSuccessSnack(context, 'Attendance saved for $marked student${marked == 1 ? '' : 's'}.');
      await reload();
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final roster = _roster;
    if (roster == null && _loading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.brandRed));
    }
    if (roster == null && _error != null) {
      return Center(
        child: Padding(padding: const EdgeInsets.all(20), child: EmptyState.error(_error!, onRetry: reload)),
      );
    }
    final data = roster!;
    int count(String status) => data.entries.where((e) => _statusOf(e) == status).length;

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            color: AppColors.brandRed,
            onRefresh: reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(data.className, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                          Text(
                            _isToday ? 'Attendance for ${data.date}' : 'Attendance log for ${data.date}',
                            style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                    if (!_isToday)
                      TextButton(
                        onPressed: () => _setDate(_today()),
                        child: const Text('Today', style: TextStyle(color: AppColors.brandRed, fontWeight: FontWeight.bold)),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                _dateBar(),
                if (_loading) ...[
                  const SizedBox(height: 10),
                  const LinearProgressIndicator(color: AppColors.brandRed),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: StatsCard(label: 'Present', value: '${count('present')}', valueColor: AppColors.success)),
                    const SizedBox(width: 8),
                    Expanded(child: StatsCard(label: 'Late', value: '${count('late')}', valueColor: AppColors.pending)),
                    const SizedBox(width: 8),
                    Expanded(child: StatsCard(label: 'Absent', value: '${count('absent')}', valueColor: AppColors.error)),
                  ],
                ),
                const SizedBox(height: 14),
                if (data.entries.isEmpty)
                  const EmptyState(icon: Icons.groups_outlined, title: 'No students in this class yet')
                else ...[
                  SectionLabel(
                    '${data.entries.length} STUDENTS',
                    trailing: _isToday
                        ? TextButton(
                            onPressed: () => _markAll('present'),
                            child: const Text('Mark the rest present', style: TextStyle(color: AppColors.brandRed, fontSize: 12)),
                          )
                        : const Text('Read-only log', style: TextStyle(color: AppColors.textSecondary, fontSize: 11.5)),
                  ),
                  for (final entry in data.entries) _row(entry),
                ],
              ],
            ),
          ),
        ),
        if (_isToday && _changes.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(color: AppColors.surface, border: Border(top: BorderSide(color: AppColors.border))),
            child: AppButton(text: 'Save Attendance (${_changes.length})', isLoading: _saving, onPressed: _save),
          ),
      ],
    );
  }

  Widget _dateBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Previous day',
            icon: const Icon(Icons.chevron_left_rounded),
            onPressed: () => _setDate(_selectedDate.subtract(const Duration(days: 1))),
          ),
          Expanded(
            child: InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.calendar_today_rounded, size: 15, color: AppColors.brandRed),
                    const SizedBox(width: 8),
                    Text(
                      _formatDateLabel(_selectedDate),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: AppColors.textPrimary),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Next day',
            icon: Icon(Icons.chevron_right_rounded, color: _isToday ? AppColors.textSecondary.withValues(alpha: 0.35) : null),
            onPressed: _isToday ? null : () => _setDate(_selectedDate.add(const Duration(days: 1))),
          ),
        ],
      ),
    );
  }

  Widget _row(RosterEntry entry) {
    final status = _statusOf(entry);
    final times = <String>[
      if (entry.day.checkInAt != null) 'In ${formatPassTime(entry.day.checkInAt!)}',
      if (entry.day.checkOutAt != null) 'Out ${formatPassTime(entry.day.checkOutAt!)}',
    ];
    final subtitle = times.isNotEmpty ? times.join(' • ') : 'Not scanned at the gate';

    Widget choice(String value, String label, Color color) => ChoiceChip(
          label: Text(label),
          selected: status == value,
          showCheckmark: false,
          selectedColor: color,
          labelStyle: TextStyle(color: status == value ? Colors.white : AppColors.textPrimary, fontSize: 12, fontWeight: FontWeight.w600),
          onSelected: (_) => setState(() {
            if (entry.day.status == value) {
              _changes.remove(entry.studentId);
            } else {
              _changes[entry.studentId] = value;
            }
          }),
        );

    final (statusLabel, statusColor) = switch (status) {
      'present' => ('Present', AppColors.success),
      'late' => ('Late', AppColors.pending),
      'absent' => ('Absent', AppColors.error),
      _ => ('Not marked', AppColors.textSecondary),
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StudentDetailScreen(studentId: entry.studentId))),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.fullName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ),
            if (_isToday)
              Wrap(
                spacing: 4,
                children: [
                  choice('present', 'P', AppColors.success),
                  choice('late', 'L', AppColors.pending),
                  choice('absent', 'A', AppColors.error),
                ],
              )
            else
              Pill(statusLabel, statusColor),
          ],
        ),
      ),
    );
  }
}
