import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/enums.dart';
import '../../../core/models/account_models.dart';
import '../../../core/services/account_service.dart';
import '../../../core/services/directory_service.dart';
import '../../../core/services/qr_share_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/private_photo.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/auth_flow.dart';
import '../data/school_api.dart';
import '../data/school_models.dart';
import '../widgets/school_ui.dart';
import 'create_pickup_pass_screen.dart';

/// One student: photo, the card QR the gate scans, today's status, how they
/// leave school, and what the viewer may do (parents and the admin can
/// change the photo and how the child leaves; the admin approves, moves
/// class or withdraws). Returns true when something changed.
class StudentDetailScreen extends StatefulWidget {
  final int studentId;

  const StudentDetailScreen({super.key, required this.studentId});

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen> {
  Student? _student;
  Object? _error;
  bool _busy = false;
  bool _changed = false;

  UserRole? get _role => AccountService.instance.activeMembership?.role;
  bool get _isAdmin => _role == UserRole.schoolAdmin;
  bool get _isParent => _role == UserRole.parent;
  bool get _canEdit => _isAdmin || _isParent;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final student = await SchoolApi.instance.student(widget.studentId);
      if (mounted) {
        setState(() {
          _student = student;
          _error = null;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  /// Runs a change, then shows the updated student.
  Future<void> _run(Future<Student?> Function() action, String done) async {
    setState(() => _busy = true);
    try {
      final updated = await action();
      if (!mounted) return;
      _changed = true;
      if (updated != null) {
        setState(() => _student = updated);
      } else {
        await _load();
      }
      if (mounted) showSuccessSnack(context, done);
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _changePhoto() async {
    final student = _student!;
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(leading: const Icon(Icons.photo_camera_rounded), title: const Text('Take a photo'), onTap: () => Navigator.pop(context, 'camera')),
            ListTile(leading: const Icon(Icons.photo_library_rounded), title: const Text('Choose from gallery'), onTap: () => Navigator.pop(context, 'gallery')),
            if (student.photoUrl != null)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                title: const Text('Remove photo', style: TextStyle(color: AppColors.error)),
                onTap: () => Navigator.pop(context, 'remove'),
              ),
          ],
        ),
      ),
    );
    if (choice == null) return;
    if (choice == 'remove') {
      await _run(() => SchoolApi.instance.removeStudentPhoto(student.id), 'Photo removed.');
      return;
    }
    final String fileName;
    final Uint8List bytes;
    try {
      final picked = await ImagePicker().pickImage(
        source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (picked == null) return;
      fileName = picked.name;
      bytes = await picked.readAsBytes();
    } catch (_) {
      // Usually the camera or photos permission was refused.
      if (mounted) showErrorSnack(context, 'Could not open the camera or gallery. Allow Hentory to use them in your phone settings.');
      return;
    }
    await _run(() => SchoolApi.instance.uploadStudentPhoto(student.id, bytes, fileName), 'Photo updated. Portal sees it at the gate.');
  }

  Future<void> _changeReleaseMode() async {
    final student = _student!;
    final mode = await showModalBottomSheet<ReleaseMode>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(padding: EdgeInsets.all(16), child: Text('How may this student leave school?', style: TextStyle(fontWeight: FontWeight.bold))),
            for (final mode in ReleaseMode.values)
              ListTile(
                leading: Icon(
                  mode == student.releaseMode ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                  color: mode == student.releaseMode ? AppColors.brandRed : AppColors.textSecondary,
                ),
                title: Text(mode.label),
                subtitle: Text(mode.help, style: const TextStyle(fontSize: 12)),
                onTap: () => Navigator.pop(context, mode),
              ),
          ],
        ),
      ),
    );
    if (mode == null || mode == student.releaseMode) return;
    await _run(() => SchoolApi.instance.updateStudent(student.id, releaseMode: mode), 'Updated: ${mode.label}.');
  }

  Future<void> _moveClass() async {
    final student = _student!;
    final schoolId = AccountService.instance.activeMembership!.organization.id;
    final List<PickItem> classes;
    try {
      classes = await DirectoryService.instance.classes(schoolId);
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
      return;
    }
    if (!mounted) return;
    final picked = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(padding: EdgeInsets.all(16), child: Text('Move to class', style: TextStyle(fontWeight: FontWeight.bold))),
            for (final c in classes)
              ListTile(
                title: Text(c.label),
                trailing: c.id == student.classId ? const Icon(Icons.check_rounded, color: AppColors.success) : null,
                onTap: () => Navigator.pop(context, c.id),
              ),
          ],
        ),
      ),
    );
    if (picked == null || picked == student.classId) return;
    await _run(() => SchoolApi.instance.updateStudent(student.id, classId: picked), 'Class changed.');
  }

  Future<void> _setStatus(String status) async {
    final student = _student!;
    if (status != 'active') {
      final sure = await confirmAction(
        context,
        title: status == 'rejected' ? 'Reject enrolment?' : 'Withdraw ${student.fullName}?',
        message: status == 'rejected'
            ? 'The parent is told the enrolment was not approved.'
            : 'The student is no longer enrolled and cannot pass the gate.',
        confirmLabel: status == 'rejected' ? 'Reject' : 'Withdraw',
      );
      if (!sure) return;
    }
    await _run(() async {
      await SchoolApi.instance.setStudentStatus(student.id, status);
      return null;
    }, status == 'active' ? '${student.fullName} is enrolled. The parent is told.' : 'Done.');
  }

  @override
  Widget build(BuildContext context) {
    final student = _student;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _changed);
      },
      child: Scaffold(
        appBar: AppBar(title: Text(student?.fullName ?? 'Student')),
        body: student == null
            ? Center(
                child: _error == null
                    ? const CircularProgressIndicator(color: AppColors.brandRed)
                    : Padding(padding: const EdgeInsets.all(20), child: EmptyState.error(_error!, onRetry: _load)),
              )
            : RefreshIndicator(color: AppColors.brandRed, onRefresh: _load, child: _buildBody(student)),
      ),
    );
  }

  Widget _buildBody(Student student) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        Center(
          child: Stack(
            children: [
              PrivatePhoto(url: student.photoUrl, initials: student.initials, radius: 46),
              if (_canEdit)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Material(
                    color: AppColors.brandRed,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _busy ? null : _changePhoto,
                      child: const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.photo_camera_rounded, size: 16, color: Colors.white)),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(student.fullName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
        const SizedBox(height: 4),
        Text(student.className, style: const TextStyle(color: AppColors.textSecondary), textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Center(
          child: student.isActive
              ? Pill(student.today.label, student.today.color)
              : Pill(student.statusLabel, student.status == 'pending' ? AppColors.pending : AppColors.error),
        ),
        const SizedBox(height: 20),
        if (_busy) const LinearProgressIndicator(color: AppColors.brandRed),
        if (student.isActive && (_isParent || _isAdmin)) ...[
          const SectionLabel('STUDENT CARD'),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
            child: Column(
              children: [
                CodeQr(data: student.qrData, code: student.code, size: 160),
                const SizedBox(height: 8),
                const Text(
                  'Portal scans this when the student arrives and, if allowed, when they leave on their own.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _busy
                        ? null
                        : () async {
                            final school = AccountService.instance.activeMembership?.organization.name;
                            try {
                              await QrShareService.shareQrJpeg(
                                qrData: student.qrData,
                                code: student.code,
                                title: 'Student Card',
                                subtitle: '${student.fullName} • ${student.className}',
                                footer: school,
                                fileName: 'student-card-${student.code}',
                                text: [
                                  'Hello ${student.fullName},',
                                  '',
                                  'Your Hentory student code :${student.code}',
                                  '',
                                  'Class: ${student.className}',
                                  if (school != null && school.isNotEmpty) 'School: $school',
                                  '',
                                  'To use Hentory in your community or school, please contact: hentoryapp@gmail.com',
                                  '',
                                  '',
                                  'Service delivered by Hentory',
                                ].join('\n'),
                                subject: 'Student card for ${student.fullName}',
                              );
                            } catch (error) {
                              if (mounted) showErrorSnack(context, error);
                            }
                          },
                    icon: const Icon(Icons.share_rounded, size: 18),
                    label: const Text('Share QR (JPEG)'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      side: const BorderSide(color: AppColors.border),
                      minimumSize: const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
        const SectionLabel('DETAILS'),
        DetailsBox(rows: {
          'Class': student.className,
          'Leaves by': student.releaseMode.label,
          if (student.parentName != null) 'Parent': student.parentName!,
          if (student.parentPhone != null) 'Parent phone': student.parentPhone!,
          'Code': student.code,
        }),
        const SizedBox(height: 16),
        if (_role != UserRole.schoolSecurity && student.isActive)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.calendar_month_rounded, color: AppColors.brandRed),
            title: const Text('Attendance history', style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: const Text('The last 30 days'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AttendanceHistoryScreen(student: student))),
          ),
        if (_canEdit && student.isActive)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.directions_walk_rounded, color: AppColors.brandRed),
            title: const Text('How the student leaves school', style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(student.releaseMode.label),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: _busy ? null : _changeReleaseMode,
          ),
        if (_isParent && student.isActive) ...[
          const SizedBox(height: 10),
          AppButton(
            text: 'Authorise Someone to Collect',
            icon: Icons.person_add_alt_1_rounded,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => CreatePickupPassScreen(initialStudentId: student.id)),
            ),
          ),
        ],
        if (_isAdmin) ...[
          const SizedBox(height: 16),
          if (student.status == 'pending') ...[
            AppButton(text: 'Approve Enrolment', icon: Icons.check_circle_rounded, onPressed: _busy ? null : () => _setStatus('active')),
            const SizedBox(height: 10),
            AppButton(text: 'Reject', isSecondary: true, onPressed: _busy ? null : () => _setStatus('rejected')),
          ] else if (student.isActive) ...[
            AppButton(text: 'Move to Another Class', isSecondary: true, icon: Icons.swap_horiz_rounded, onPressed: _busy ? null : _moveClass),
            const SizedBox(height: 10),
            AppButton(text: 'Withdraw Student', isSecondary: true, icon: Icons.person_remove_rounded, onPressed: _busy ? null : () => _setStatus('withdrawn')),
          ] else
            AppButton(text: 'Re-enrol', icon: Icons.restart_alt_rounded, onPressed: _busy ? null : () => _setStatus('active')),
        ],
      ],
    );
  }
}

/// A student's attendance over the last 30 days.
class AttendanceHistoryScreen extends StatefulWidget {
  final Student student;

  const AttendanceHistoryScreen({super.key, required this.student});

  @override
  State<AttendanceHistoryScreen> createState() => _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  late Future<AttendanceHistory> _history = SchoolApi.instance.attendanceHistory(widget.student.id);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${widget.student.fullName.split(' ').first}\'s Attendance')),
      body: FutureBuilder<AttendanceHistory>(
        future: _history,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: EmptyState.error(snapshot.error!, onRetry: () => setState(() => _history = SchoolApi.instance.attendanceHistory(widget.student.id))),
            );
          }
          final history = snapshot.data;
          if (history == null) return const Center(child: CircularProgressIndicator(color: AppColors.brandRed));
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  Expanded(child: StatsCard(label: 'Present', value: '${history.present}', valueColor: AppColors.success)),
                  const SizedBox(width: 10),
                  Expanded(child: StatsCard(label: 'Late', value: '${history.late}', valueColor: AppColors.pending)),
                  const SizedBox(width: 10),
                  Expanded(child: StatsCard(label: 'Absent', value: '${history.absent}', valueColor: AppColors.error)),
                ],
              ),
              const SizedBox(height: 20),
              SectionLabel('${history.from} TO ${history.to}'),
              if (history.records.isEmpty)
                const EmptyState(icon: Icons.event_busy_rounded, title: 'No attendance recorded yet')
              else
                for (final record in history.records)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: Icon(
                        record.status == 'absent' ? Icons.cancel_rounded : Icons.check_circle_rounded,
                        color: record.status == 'absent' ? AppColors.error : (record.status == 'late' ? AppColors.pending : AppColors.success),
                      ),
                      title: Text(record.date, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(
                        [
                          record.status[0].toUpperCase() + record.status.substring(1),
                          if (record.checkInAt != null) 'in ${formatPassTime(record.checkInAt!)}',
                          if (record.checkOutAt != null) 'out ${formatPassTime(record.checkOutAt!)}',
                        ].join(' • '),
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}
