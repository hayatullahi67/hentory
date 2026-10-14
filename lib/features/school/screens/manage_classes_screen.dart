import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../models/school_models.dart';

class ManageClassesScreen extends StatefulWidget {
  const ManageClassesScreen({super.key});

  @override
  State<ManageClassesScreen> createState() => _ManageClassesScreenState();
}

class _ManageClassesScreenState extends State<ManageClassesScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showCreateClassSheet() {
    final nameController = TextEditingController();
    String selectedTeacher = 'Unassigned';
    String selectedLevel = 'Primary';

    final schoolService = SchoolService.instance;
    final teachersList = ['Unassigned'] + schoolService.teachers.map((t) => t.name).toList();
    final levels = ['Nursery', 'Primary', 'Junior Secondary', 'Senior Secondary'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const Text(
                    'Create Single Class',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Add a new classroom to Apex Academy',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),

                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Class Name',
                      hintText: 'e.g. Primary 4A, JSS 1 Gold...',
                    ),
                  ),
                  const SizedBox(height: 14),

                  DropdownButtonFormField<String>(
                    initialValue: selectedLevel,
                    decoration: const InputDecoration(labelText: 'Academic Stage / Level'),
                    items: levels.map((lvl) => DropdownMenuItem(value: lvl, child: Text(lvl))).toList(),
                    onChanged: (val) {
                      if (val != null) selectedLevel = val;
                    },
                  ),
                  const SizedBox(height: 14),

                  DropdownButtonFormField<String>(
                    initialValue: 'Unassigned',
                    decoration: const InputDecoration(labelText: 'Assign Class Teacher'),
                    items: teachersList.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                    onChanged: (val) {
                      if (val != null) selectedTeacher = val;
                    },
                  ),
                  const SizedBox(height: 24),

                  AppButton(
                    text: 'Create Class',
                    onPressed: () {
                      final name = nameController.text.trim();
                      if (name.isNotEmpty) {
                        final newClass = SchoolClassModel(
                          id: 'cls_${DateTime.now().millisecondsSinceEpoch}',
                          name: name,
                          level: selectedLevel,
                          teacherName: selectedTeacher,
                        );
                        schoolService.addClass(newClass);
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Class "$name" has been created successfully.'),
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: AppColors.success,
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showBulkAddClassesSheet() {
    final customBatchController = TextEditingController();
    String selectedPreset = 'Primary 1 to Primary 6';

    final presetMap = {
      'Primary 1 to Primary 6': {
        'level': 'Primary',
        'classes': ['Primary 1', 'Primary 2', 'Primary 3', 'Primary 4', 'Primary 5', 'Primary 6'],
      },
      'JSS 1 to JSS 3 (Junior Secondary)': {
        'level': 'Junior Secondary',
        'classes': ['JSS 1', 'JSS 2', 'JSS 3'],
      },
      'SSS 1 to SSS 3 (Senior Secondary)': {
        'level': 'Senior Secondary',
        'classes': ['SSS 1', 'SSS 2', 'SSS 3'],
      },
      'Creche & Nursery 1 to 3': {
        'level': 'Nursery',
        'classes': ['Creche', 'Nursery 1', 'Nursery 2', 'Nursery 3', 'Kindergarten'],
      },
      'Custom Batch (Enter Below)': {
        'level': 'General',
        'classes': <String>[],
      },
    };

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final isCustom = selectedPreset == 'Custom Batch (Enter Below)';
            final previewList = isCustom
                ? customBatchController.text
                    .split(RegExp(r'[,\n]'))
                    .map((s) => s.trim())
                    .where((s) => s.isNotEmpty)
                    .toList()
                : (presetMap[selectedPreset]!['classes'] as List<String>);

            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: AppColors.border,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.bolt_rounded, color: AppColors.primaryGold, size: 22),
                          SizedBox(width: 6),
                          Text(
                            'Bulk Add Classes',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Quickly generate multiple class levels at once for your academic curriculum.',
                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),

                      const Text(
                        'SELECT CLASS PRESET',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textSecondary,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 8),

                      DropdownButtonFormField<String>(
                        initialValue: selectedPreset,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        ),
                        items: presetMap.keys.map((p) {
                          return DropdownMenuItem(value: p, child: Text(p, style: const TextStyle(fontSize: 13)));
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() => selectedPreset = val);
                          }
                        },
                      ),
                      const SizedBox(height: 14),

                      if (isCustom) ...[
                        const Text(
                          'ENTER CLASS NAMES (Comma or Line Separated)',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textSecondary,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: customBatchController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            hintText: 'e.g. Grade 1A, Grade 1B, Grade 2A, Grade 2B...',
                          ),
                          onChanged: (_) => setModalState(() {}),
                        ),
                        const SizedBox(height: 14),
                      ],

                      // Preview of classes to add
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'CLASSES TO BE ADDED',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                Text(
                                  '${previewList.length} items',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primaryGold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            if (previewList.isEmpty)
                              const Text(
                                'No classes specified yet.',
                                style: TextStyle(fontSize: 12, color: AppColors.textMuted, fontStyle: FontStyle.italic),
                              )
                            else
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: previewList.map((cls) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryGold.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.2)),
                                    ),
                                    child: Text(
                                      cls,
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primaryGold),
                                    ),
                                  );
                                }).toList(),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      AppButton(
                        text: 'Add ${previewList.length} Classes in Bulk',
                        onPressed: previewList.isEmpty
                            ? null
                            : () {
                                final level = presetMap[selectedPreset]!['level'] as String;
                                SchoolService.instance.addClassesBulk(previewList, level: level);
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Successfully added ${previewList.length} classes in bulk!'),
                                    behavior: SnackBarBehavior.floating,
                                    backgroundColor: AppColors.success,
                                  ),
                                );
                              },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showDeleteConfirm(BuildContext context, SchoolClassModel cls) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Delete Class', style: TextStyle(fontWeight: FontWeight.bold)),
          content: Text('Are you sure you want to remove "${cls.name}" from Apex Academy?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                minimumSize: const Size(80, 36),
              ),
              onPressed: () {
                SchoolService.instance.deleteClass(cls.id);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Class "${cls.name}" removed.'),
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: AppColors.error,
                  ),
                );
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  void _showClassDetails(SchoolClassModel classItem) {
    final schoolService = SchoolService.instance;
    final studentsInClass = schoolService.students.where((s) => s.className == classItem.name).toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          minChildSize: 0.4,
          expand: false,
          builder: (context, scrollController) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 4.0),
                  child: Text(
                    '${classItem.name} • Student Roster',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    textAlign: TextAlign.center,
                  ),
                ),
                Text(
                  'Lead Teacher: ${classItem.teacherName} | Level: ${classItem.level}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  textAlign: TextAlign.center,
                ),
                const Divider(height: 20),
                Expanded(
                  child: studentsInClass.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: const [
                                Icon(Icons.school_outlined, size: 40, color: AppColors.textMuted),
                                SizedBox(height: 8),
                                Text(
                                  'No students enrolled in this class yet.',
                                  style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.builder(
                          controller: scrollController,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                          itemCount: studentsInClass.length,
                          itemBuilder: (context, index) {
                            final student = studentsInClass[index];
                            final isPresent = student.status == 'Present' || student.status == 'Late';
                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                dense: true,
                                title: Text(student.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                subtitle: Text('Parent: ${student.parentName} (${student.pickupMode})', style: const TextStyle(fontSize: 11)),
                                trailing: StatusBadge.custom(
                                  text: isPresent ? 'PRESENT' : 'ABSENT',
                                  color: isPresent ? AppColors.success : AppColors.error,
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final schoolService = SchoolService.instance;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Manage Classes'),
        actions: [
          IconButton(
            icon: const Icon(Icons.bolt_rounded, color: AppColors.primaryGold),
            tooltip: 'Bulk Add Classes',
            onPressed: _showBulkAddClassesSheet,
          ),
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: 'Add Single Class',
            onPressed: _showCreateClassSheet,
          ),
        ],
      ),
      body: SafeArea(
        child: AnimatedBuilder(
          animation: schoolService,
          builder: (context, child) {
            final q = _searchQuery.toLowerCase().trim();
            final filteredClasses = schoolService.classes.where((c) {
              if (q.isEmpty) return true;
              return c.name.toLowerCase().contains(q) ||
                  c.teacherName.toLowerCase().contains(q) ||
                  c.level.toLowerCase().contains(q);
            }).toList();

            return Column(
              children: [
                // Search Bar & Action Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
                  child: Column(
                    children: [
                      TextField(
                        controller: _searchController,
                        onChanged: (val) => setState(() => _searchQuery = val),
                        decoration: InputDecoration(
                          hintText: 'Search class (e.g. Primary 3, JSS 1, teacher)...',
                          prefixIcon: const Icon(Icons.search_rounded, size: 20),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded, size: 18),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                )
                              : null,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'SHOWING ${filteredClasses.length} OF ${schoolService.classes.length} CLASSES',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textSecondary,
                              letterSpacing: 0.8,
                            ),
                          ),
                          InkWell(
                            onTap: _showBulkAddClassesSheet,
                            borderRadius: BorderRadius.circular(6),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: const [
                                  Icon(Icons.bolt_rounded, size: 14, color: AppColors.primaryGold),
                                  SizedBox(width: 2),
                                  Text(
                                    'Bulk Add',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primaryGold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Class Cards List
                Expanded(
                  child: filteredClasses.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32.0),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.search_off_rounded, size: 48, color: AppColors.textMuted),
                                const SizedBox(height: 12),
                                const Text(
                                  'No matching classes found.',
                                  style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
                                ),
                                const SizedBox(height: 12),
                                OutlinedButton.icon(
                                  icon: const Icon(Icons.bolt_rounded, size: 16),
                                  label: const Text('Bulk Add Classes'),
                                  onPressed: _showBulkAddClassesSheet,
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.builder(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 80),
                          itemCount: filteredClasses.length,
                          itemBuilder: (context, index) {
                            final classItem = filteredClasses[index];
                            final hasTeacher = classItem.teacherName != 'Unassigned';

                            // Real-time student count from students list
                            final enrolledStudents = schoolService.students
                                .where((s) => s.className.toLowerCase() == classItem.name.toLowerCase())
                                .toList();
                            final count = enrolledStudents.isNotEmpty ? enrolledStudents.length : classItem.studentsCount;
                            final presentCount = enrolledStudents.where((s) => s.status == 'Present' || s.status == 'Late').length;

                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: InkWell(
                                onTap: () => _showClassDetails(classItem),
                                borderRadius: BorderRadius.circular(12),
                                child: Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Row(
                                              children: [
                                                Text(
                                                  classItem.name,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 16,
                                                    color: AppColors.textPrimary,
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: AppColors.background,
                                                    borderRadius: BorderRadius.circular(4),
                                                    border: Border.all(color: AppColors.border),
                                                  ),
                                                  child: Text(
                                                    classItem.level,
                                                    style: const TextStyle(
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.w600,
                                                      color: AppColors.textSecondary,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                                            tooltip: 'Delete Class',
                                            onPressed: () => _showDeleteConfirm(context, classItem),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.person_pin_rounded,
                                            size: 15,
                                            color: hasTeacher ? AppColors.success : AppColors.textMuted,
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              'Teacher: ${classItem.teacherName}',
                                              style: TextStyle(
                                                color: hasTeacher ? AppColors.textPrimary : AppColors.textMuted,
                                                fontSize: 12,
                                                fontWeight: hasTeacher ? FontWeight.w600 : FontWeight.normal,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const Divider(height: 20),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          _buildStatItem('Enrolled', '$count'),
                                          _buildStatItem(
                                            'Present',
                                            enrolledStudents.isNotEmpty ? '$presentCount' : '${classItem.present}',
                                            color: AppColors.success,
                                          ),
                                          _buildStatItem(
                                            'Absent',
                                            enrolledStudents.isNotEmpty ? '${count - presentCount}' : '${classItem.absent}',
                                            color: AppColors.error,
                                          ),
                                          const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted, size: 20),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateClassSheet,
        backgroundColor: AppColors.primaryGold,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('New Class', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
      ),
    );
  }

  Widget _buildStatItem(String label, String count, {Color? color}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textMuted, fontWeight: FontWeight.w600)),
        const SizedBox(height: 2),
        Text(
          count,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: color ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
