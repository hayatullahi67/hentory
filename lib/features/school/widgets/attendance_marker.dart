import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/auth_flow.dart';
import '../data/school_api.dart';
import '../data/school_models.dart';
import '../screens/student_detail_screen.dart';
import 'school_ui.dart';

/// Today's attendance for one class: each student with Present / Late /
/// Absent, and a Save button. A teacher gets their own class ([classId]
/// null); the admin passes the class to mark.
class AttendanceMarker extends StatefulWidget {
  final int? classId;

  const AttendanceMarker({super.key, this.classId});

  @override
  State<AttendanceMarker> createState() => AttendanceMarkerState();
}

class AttendanceMarkerState extends State<AttendanceMarker> {
  ClassRoster? _roster;
  Object? _error;
  final Map<int, String> _changes = {};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    try {
      final roster = await SchoolApi.instance.roster(classId: widget.classId);
      if (mounted) {
        setState(() {
          _roster = roster;
          _error = null;
          _changes.clear();
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  String _statusOf(RosterEntry entry) => _changes[entry.studentId] ?? entry.day.status;

  void _markAll(String status) {
    final roster = _roster;
    if (roster == null) return;
    setState(() {
      for (final entry in roster.entries) {
        if (entry.day.status == 'not_marked' && !_changes.containsKey(entry.studentId)) _changes[entry.studentId] = status;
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
    if (roster == null) {
      return Center(
        child: _error == null
            ? const CircularProgressIndicator(color: AppColors.brandRed)
            : Padding(padding: const EdgeInsets.all(20), child: EmptyState.error(_error!, onRetry: reload)),
      );
    }
    int count(String status) => roster.entries.where((e) => _statusOf(e) == status).length;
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
                Text(roster.className, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                Text('Attendance for ${roster.date}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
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
                if (roster.entries.isEmpty)
                  const EmptyState(icon: Icons.groups_outlined, title: 'No students in this class yet')
                else ...[
                  SectionLabel(
                    '${roster.entries.length} STUDENTS',
                    trailing: TextButton(
                      onPressed: () => _markAll('present'),
                      child: const Text('Mark the rest present', style: TextStyle(color: AppColors.brandRed, fontSize: 12)),
                    ),
                  ),
                  for (final entry in roster.entries) _row(entry),
                ],
              ],
            ),
          ),
        ),
        if (_changes.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(color: AppColors.surface, border: Border(top: BorderSide(color: AppColors.border))),
            child: AppButton(text: 'Save Attendance (${_changes.length})', isLoading: _saving, onPressed: _save),
          ),
      ],
    );
  }

  Widget _row(RosterEntry entry) {
    final status = _statusOf(entry);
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
                    Text(entry.day.checkInAt != null ? 'Arrived ${formatPassTime(entry.day.checkInAt!)}' : 'Not scanned at the gate',
                        style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ),
            Wrap(
              spacing: 4,
              children: [
                choice('present', 'P', AppColors.success),
                choice('late', 'L', AppColors.pending),
                choice('absent', 'A', AppColors.error),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
