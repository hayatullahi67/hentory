import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/auth_flow.dart';
import '../data/school_api.dart';
import '../data/school_models.dart';
import '../widgets/attendance_marker.dart';
import '../widgets/school_ui.dart';

/// The school's classes: their teachers, students and today's attendance.
/// Teachers and parents choose from these, so they must exist first.
class SchoolClassesScreen extends StatefulWidget {
  const SchoolClassesScreen({super.key});

  @override
  State<SchoolClassesScreen> createState() => _SchoolClassesScreenState();
}

class _SchoolClassesScreenState extends State<SchoolClassesScreen> {
  List<SchoolClassInfo>? _classes;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final classes = await SchoolApi.instance.classes();
      if (mounted) {
        setState(() {
          _classes = classes;
          _error = null;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  Future<String?> _askText({required String title, required String label, String initial = '', String? hint, String? help}) {
    final controller = TextEditingController(text: initial);
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 4, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                textInputAction: TextInputAction.done,
                onSubmitted: (value) => Navigator.pop(context, value),
                decoration: InputDecoration(labelText: label, hintText: hint),
              ),
              if (help != null) ...[
                const SizedBox(height: 8),
                Text(help, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
              const SizedBox(height: 20),
              AppButton(text: 'Save', onPressed: () => Navigator.pop(context, controller.text)),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _add() async {
    final text = await _askText(
      title: 'Add Classes',
      label: 'Class names',
      hint: 'e.g. Primary 1, Primary 2, JSS 1',
      help: 'Separate several classes with commas.',
    );
    if (text == null) return;
    final names = text.split(',').map((n) => n.trim()).where((n) => n.isNotEmpty).toSet().toList();
    if (names.isEmpty) return;
    try {
      final (added, skipped) = await SchoolApi.instance.addClasses(names);
      if (!mounted) return;
      showSuccessSnack(context, '$added class${added == 1 ? '' : 'es'} added${skipped > 0 ? ', $skipped already existed' : ''}.');
      _load();
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    }
  }

  Future<void> _rename(SchoolClassInfo schoolClass) async {
    final name = await _askText(title: 'Rename Class', label: 'Class name', initial: schoolClass.name);
    if (name == null || name.trim().isEmpty || name.trim() == schoolClass.name) return;
    try {
      await SchoolApi.instance.renameClass(schoolClass.id, name);
      if (mounted) showSuccessSnack(context, 'Class renamed.');
      _load();
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    }
  }

  Future<void> _delete(SchoolClassInfo schoolClass) async {
    final sure = await confirmAction(
      context,
      title: 'Remove ${schoolClass.name}?',
      message: 'This only works when no teacher or student is in the class.',
      confirmLabel: 'Remove',
    );
    if (!sure) return;
    try {
      await SchoolApi.instance.deleteClass(schoolClass.id);
      if (mounted) showSuccessSnack(context, '${schoolClass.name} removed.');
      _load();
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final classes = _classes;
    return Scaffold(
      appBar: AppBar(title: const Text('Classes')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        backgroundColor: AppColors.brandRed,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Classes'),
      ),
      body: RefreshIndicator(
        color: AppColors.brandRed,
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
          children: [
            if (classes == null && _error != null)
              EmptyState.error(_error!, onRetry: _load)
            else if (classes == null)
              const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: AppColors.brandRed)))
            else if (classes.isEmpty)
              EmptyState(
                icon: Icons.class_outlined,
                title: 'No classes yet',
                message: 'Add your classes so teachers and parents can sign up.',
                actionLabel: 'Add Classes',
                onAction: _add,
              )
            else
              for (final schoolClass in classes)
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => Scaffold(appBar: AppBar(title: Text(schoolClass.name)), body: AttendanceMarker(classId: schoolClass.id)),
                      ),
                    ),
                    title: Text(schoolClass.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(
                      [
                        '${schoolClass.studentCount} students',
                        schoolClass.teachers.isEmpty ? 'No teacher' : schoolClass.teachers.map((t) => t.fullName).join(', '),
                        'Today: ${schoolClass.presentToday} present, ${schoolClass.absentToday} absent, ${schoolClass.notMarkedToday} not marked',
                      ].join('\n'),
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                    ),
                    isThreeLine: true,
                    trailing: PopupMenuButton<String>(
                      onSelected: (action) => action == 'rename' ? _rename(schoolClass) : _delete(schoolClass),
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'rename', child: Text('Rename')),
                        PopupMenuItem(value: 'delete', child: Text('Remove')),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
