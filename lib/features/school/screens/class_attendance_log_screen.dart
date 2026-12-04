import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../data/school_api.dart';
import '../data/school_models.dart';
import '../widgets/attendance_marker.dart';
import '../widgets/school_ui.dart';
import 'school_classes_screen.dart';

/// School Admin view of per-class attendance logs: pick any class in the
/// school and browse its attendance register / historical logs by date.
class ClassAttendanceLogScreen extends StatefulWidget {
  final int? initialClassId;

  const ClassAttendanceLogScreen({super.key, this.initialClassId});

  @override
  State<ClassAttendanceLogScreen> createState() => _ClassAttendanceLogScreenState();
}

class _ClassAttendanceLogScreenState extends State<ClassAttendanceLogScreen> {
  List<SchoolClassInfo>? _classes;
  int? _selectedClassId;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _loadClasses();
  }

  Future<void> _loadClasses() async {
    try {
      final classes = await SchoolApi.instance.classes();
      if (!mounted) return;
      int? selected = widget.initialClassId;
      if (selected == null || !classes.any((c) => c.id == selected)) {
        selected = classes.isNotEmpty ? classes.first.id : null;
      }
      setState(() {
        _classes = classes;
        _selectedClassId = selected;
        _error = null;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final classes = _classes;
    return Scaffold(
      appBar: AppBar(title: const Text('Class Attendance Log')),
      body: classes == null
          ? Center(
              child: _error == null
                  ? const CircularProgressIndicator(color: AppColors.brandRed)
                  : Padding(padding: const EdgeInsets.all(20), child: EmptyState.error(_error!, onRetry: _loadClasses)),
            )
          : classes.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: EmptyState(
                    icon: Icons.class_outlined,
                    title: 'No classes yet',
                    message: 'Add your school\'s classes first to track attendance by class.',
                    actionLabel: 'Add Classes',
                    onAction: () async {
                      await Navigator.push(context, MaterialPageRoute(builder: (_) => const SchoolClassesScreen()));
                      if (mounted) _loadClasses();
                    },
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                      child: DropdownButtonFormField<int>(
                        initialValue: _selectedClassId,
                        isExpanded: true,
                        dropdownColor: AppColors.surface,
                        decoration: const InputDecoration(
                          labelText: 'Select Class',
                          prefixIcon: Icon(Icons.class_rounded, size: 20),
                        ),
                        items: classes
                            .map((c) => DropdownMenuItem(value: c.id, child: Text('${c.name} (${c.studentCount})')))
                            .toList(),
                        onChanged: (value) {
                          if (value != null) setState(() => _selectedClassId = value);
                        },
                      ),
                    ),
                    Expanded(
                      child: AttendanceMarker(classId: _selectedClassId),
                    ),
                  ],
                ),
    );
  }
}
