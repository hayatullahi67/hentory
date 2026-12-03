import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../estate/data/estate_models.dart' show formatMoment, formatWindow;

export '../../../core/models/paged.dart';
export '../../estate/data/estate_models.dart' show formatMoment, formatWindow, formatPassDate, formatPassTime;

DateTime? _date(Object? value) => value is String ? DateTime.tryParse(value)?.toLocal() : null;

String _capitalize(String value) => value.isEmpty ? value : value[0].toUpperCase() + value.substring(1);

/// A school day as the backend writes it: "2026-10-15".
String schoolDay(DateTime day) =>
    '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

/// How a child may leave school.
enum ReleaseMode {
  authorizedPickup('authorized_pickup', 'Pickup pass only', 'Only someone with a pickup pass from a parent can collect them.'),
  selfRelease('self_release', 'May leave alone', 'The student can walk out on their own after school.'),
  schoolBus('school_bus', 'School bus', 'The student goes home on the school bus.');

  final String key;
  final String label;
  final String help;
  const ReleaseMode(this.key, this.label, this.help);

  static ReleaseMode fromKey(String? key) => values.firstWhere((m) => m.key == key, orElse: () => authorizedPickup);
}

/// Who a pickup pass is for, as the backend names it.
const pickupRelationships = {
  'uncle': 'Uncle',
  'aunt': 'Aunt',
  'driver': 'Driver',
  'grandparent': 'Grandparent',
  'sibling': 'Sibling',
  'other': 'Other',
};

/// A student's day: whether they are marked present, arrived and left.
class SchoolDayStatus {
  /// present, late, absent or not_marked.
  final String status;
  final DateTime? checkInAt;
  final DateTime? checkOutAt;
  final String? releaseType;
  final bool onCampus;

  const SchoolDayStatus({required this.status, this.checkInAt, this.checkOutAt, this.releaseType, this.onCampus = false});

  factory SchoolDayStatus.fromJson(Object? json) {
    final map = json is Map ? json : const {};
    return SchoolDayStatus(
      status: map['status'] as String? ?? 'not_marked',
      checkInAt: _date(map['checkInAt']),
      checkOutAt: _date(map['checkOutAt']),
      releaseType: map['releaseType'] as String?,
      onCampus: map['onCampus'] as bool? ?? false,
    );
  }

  /// "At school since 7:42 AM", "Left at 2:05 PM (pickup pass)", "Absent"...
  String get label {
    if (checkOutAt != null) {
      final how = switch (releaseType) {
        'pickup_pass' => ' with a pickup pass',
        'school_bus' => ' by school bus',
        'self_release' => ' on their own',
        _ => '',
      };
      return 'Left school ${formatMoment(checkOutAt!)}$how';
    }
    if (onCampus) return checkInAt != null ? 'At school since ${formatMoment(checkInAt!)}' : 'At school (${_capitalize(status)})';
    return switch (status) {
      'absent' => 'Absent today',
      'not_marked' => 'Not arrived yet',
      _ => _capitalize(status),
    };
  }

  Color get color {
    if (checkOutAt != null) return AppColors.textSecondary;
    if (onCampus) return AppColors.success;
    if (status == 'absent') return AppColors.error;
    return AppColors.pending;
  }
}

/// A child at the school.
class Student {
  final int id;

  /// Printed on the student's card; what the gate scans.
  final String code;
  final String qrData;
  final String fullName;

  /// pending, active, rejected or withdrawn.
  final String status;
  final ReleaseMode releaseMode;
  final String? photoUrl;
  final int? classId;
  final String className;
  final int? parentMembershipId;
  final String? parentName;
  final String? parentPhone;
  final SchoolDayStatus today;
  final DateTime createdAt;

  const Student({
    required this.id,
    required this.code,
    required this.qrData,
    required this.fullName,
    required this.status,
    required this.releaseMode,
    required this.className,
    required this.today,
    required this.createdAt,
    this.photoUrl,
    this.classId,
    this.parentMembershipId,
    this.parentName,
    this.parentPhone,
  });

  factory Student.fromJson(Map<String, dynamic> json) {
    final schoolClass = json['class'];
    final parent = json['parent'];
    return Student(
      id: json['id'] as int,
      code: json['code'] as String? ?? '',
      qrData: json['qrData'] as String? ?? json['code'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      status: json['status'] as String? ?? 'pending',
      releaseMode: ReleaseMode.fromKey(json['releaseMode'] as String?),
      photoUrl: json['photoUrl'] as String?,
      classId: schoolClass is Map ? schoolClass['id'] as int? : null,
      className: schoolClass is Map ? schoolClass['name'] as String? ?? '' : '',
      parentMembershipId: parent is Map ? parent['membershipId'] as int? : null,
      parentName: parent is Map ? parent['fullName'] as String? : null,
      parentPhone: parent is Map ? parent['phone'] as String? : null,
      today: SchoolDayStatus.fromJson(json['today']),
      createdAt: _date(json['createdAt']) ?? DateTime.now(),
    );
  }

  bool get isActive => status == 'active';

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return parts.isEmpty ? '?' : parts[0][0].toUpperCase();
  }

  String get statusLabel => switch (status) {
        'pending' => 'Waiting for approval',
        'rejected' => 'Not approved',
        'withdrawn' => 'Withdrawn',
        _ => 'Enrolled',
      };
}

/// A parent's permission for someone to collect their child, once, inside a time window.
class PickupPass {
  final int id;
  final String code;
  final String qrData;

  /// active, expired, used or revoked.
  final String status;
  final int studentId;
  final String studentName;
  final String className;
  final String? parentName;
  final String collectorName;
  final String collectorPhone;
  final String relationship;
  final String? notes;
  final DateTime validFrom;
  final DateTime validTo;
  final DateTime? usedAt;
  final String? releasedByName;

  const PickupPass({
    required this.id,
    required this.code,
    required this.qrData,
    required this.status,
    required this.studentId,
    required this.studentName,
    required this.className,
    required this.collectorName,
    required this.collectorPhone,
    required this.relationship,
    required this.validFrom,
    required this.validTo,
    this.parentName,
    this.notes,
    this.usedAt,
    this.releasedByName,
  });

  factory PickupPass.fromJson(Map<String, dynamic> json) {
    final student = json['student'] as Map<String, dynamic>? ?? const {};
    final schoolClass = student['class'];
    final parent = json['parent'];
    final releasedBy = json['releasedBy'];
    return PickupPass(
      id: json['id'] as int,
      code: json['code'] as String? ?? '',
      qrData: json['qrData'] as String? ?? json['code'] as String? ?? '',
      status: json['status'] as String? ?? 'expired',
      studentId: student['id'] as int? ?? 0,
      studentName: student['fullName'] as String? ?? '',
      className: schoolClass is Map ? schoolClass['name'] as String? ?? '' : '',
      parentName: parent is Map ? parent['fullName'] as String? : null,
      collectorName: json['collectorName'] as String? ?? '',
      collectorPhone: json['collectorPhone'] as String? ?? '',
      relationship: json['relationship'] as String? ?? 'other',
      notes: json['notes'] as String?,
      validFrom: _date(json['validFrom']) ?? DateTime.now(),
      validTo: _date(json['validTo']) ?? DateTime.now(),
      usedAt: _date(json['usedAt']),
      releasedByName: releasedBy is Map ? releasedBy['fullName'] as String? : null,
    );
  }

  String get relationshipLabel => pickupRelationships[relationship] ?? _capitalize(relationship);
  String get windowText => formatWindow(validFrom, validTo);
  bool get canRevoke => status == 'active';

  String get statusLabel => switch (status) {
        'active' => 'Active',
        'used' => 'Used',
        'revoked' => 'Revoked',
        _ => 'Expired',
      };

  Color get statusColor => switch (status) {
        'active' => AppColors.primaryGold,
        'used' => AppColors.success,
        'revoked' => AppColors.error,
        _ => AppColors.textSecondary,
      };

  /// What the collector is sent when the pass is shared.
  String shareText({required String schoolName}) => [
        'Hello $collectorName,',
        '',
        'Your one-time Hentory pickup code :$code',
        '',
        'Student: $studentName ($className)',
        'School: $schoolName',
        'Valid: $windowText',
        '',
        'To use Hentory in your community or school, please contact: hentoryapp@gmail.com',
        '',
        '',
        'Service delivered by Hentory',
      ].join('\n');
}

/// One student on a class attendance list.
class RosterEntry {
  final int studentId;
  final String fullName;
  final String code;
  final ReleaseMode releaseMode;
  final SchoolDayStatus day;

  const RosterEntry({required this.studentId, required this.fullName, required this.code, required this.releaseMode, required this.day});

  factory RosterEntry.fromJson(Map<String, dynamic> json) => RosterEntry(
        studentId: json['studentId'] as int,
        fullName: json['fullName'] as String? ?? '',
        code: json['code'] as String? ?? '',
        releaseMode: ReleaseMode.fromKey(json['releaseMode'] as String?),
        day: SchoolDayStatus.fromJson(json),
      );
}

/// A class's attendance list for one day.
class ClassRoster {
  final int classId;
  final String className;
  final String date;
  final List<RosterEntry> entries;

  const ClassRoster({required this.classId, required this.className, required this.date, required this.entries});

  factory ClassRoster.fromJson(Map<String, dynamic> json) {
    final schoolClass = json['class'] as Map<String, dynamic>? ?? const {};
    final roster = json['roster'];
    return ClassRoster(
      classId: schoolClass['id'] as int? ?? 0,
      className: schoolClass['name'] as String? ?? '',
      date: json['date'] as String? ?? '',
      entries: roster is List ? roster.whereType<Map<String, dynamic>>().map(RosterEntry.fromJson).toList() : const [],
    );
  }

  int count(String status) => entries.where((e) => e.day.status == status).length;
}

/// One day in a student's attendance history.
class AttendanceRecord {
  final String date;
  final String status;
  final DateTime? checkInAt;
  final DateTime? checkOutAt;
  final String? releaseType;

  const AttendanceRecord({required this.date, required this.status, this.checkInAt, this.checkOutAt, this.releaseType});

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) => AttendanceRecord(
        date: json['date'] as String? ?? '',
        status: json['status'] as String? ?? '',
        checkInAt: _date(json['checkInAt']),
        checkOutAt: _date(json['checkOutAt']),
        releaseType: json['releaseType'] as String?,
      );
}

class AttendanceHistory {
  final String from;
  final String to;
  final int present;
  final int late;
  final int absent;
  final List<AttendanceRecord> records;

  const AttendanceHistory({
    required this.from,
    required this.to,
    required this.present,
    required this.late,
    required this.absent,
    required this.records,
  });

  factory AttendanceHistory.fromJson(Map<String, dynamic> json) {
    final summary = json['summary'] as Map<String, dynamic>? ?? const {};
    final records = json['records'];
    int n(String key) => (summary[key] as num?)?.toInt() ?? 0;
    return AttendanceHistory(
      from: json['from'] as String? ?? '',
      to: json['to'] as String? ?? '',
      present: n('present'),
      late: n('late'),
      absent: n('absent'),
      records: records is List ? records.whereType<Map<String, dynamic>>().map(AttendanceRecord.fromJson).toList() : const [],
    );
  }
}

/// What the school gate learned about a scanned or typed code: a student's
/// card, or a pickup pass.
class SchoolGateLookup {
  /// student, pickup_pass or unknown.
  final String kind;
  final String verdict;
  final String message;
  final bool canCheckIn;
  final bool canRelease;
  final Student? student;
  final PickupPass? pickupPass;

  const SchoolGateLookup({
    required this.kind,
    required this.verdict,
    required this.message,
    required this.canCheckIn,
    required this.canRelease,
    this.student,
    this.pickupPass,
  });

  factory SchoolGateLookup.fromJson(Map<String, dynamic> json) {
    final student = json['student'];
    final pass = json['pickupPass'];
    return SchoolGateLookup(
      kind: json['kind'] as String? ?? 'unknown',
      verdict: json['verdict'] as String? ?? 'invalid',
      message: json['message'] as String? ?? '',
      canCheckIn: json['canCheckIn'] as bool? ?? false,
      canRelease: json['canRelease'] as bool? ?? false,
      student: student is Map<String, dynamic> ? Student.fromJson(student) : null,
      pickupPass: pass is Map<String, dynamic> ? PickupPass.fromJson(pass) : null,
    );
  }

  bool get canAct => canCheckIn || canRelease;
}

/// One event at the school gate: an arrival, a release or a refusal.
class SchoolGateLogEntry {
  final int id;
  final DateTime time;

  /// arrival or release.
  final String action;

  /// success or denied.
  final String result;
  final String? reason;
  final String code;
  final String? studentName;
  final String? className;
  final String? collectorName;
  final String? collectorRelationship;
  final String officerName;

  const SchoolGateLogEntry({
    required this.id,
    required this.time,
    required this.action,
    required this.result,
    required this.code,
    required this.officerName,
    this.reason,
    this.studentName,
    this.className,
    this.collectorName,
    this.collectorRelationship,
  });

  factory SchoolGateLogEntry.fromJson(Map<String, dynamic> json) {
    final student = json['student'];
    final collector = json['collector'];
    final officer = json['officer'];
    return SchoolGateLogEntry(
      id: json['id'] as int,
      time: _date(json['time']) ?? DateTime.now(),
      action: json['action'] as String? ?? 'arrival',
      result: json['result'] as String? ?? 'denied',
      reason: json['reason'] as String?,
      code: json['code'] as String? ?? '',
      studentName: student is Map ? student['fullName'] as String? : null,
      className: student is Map ? student['class'] as String? : null,
      collectorName: collector is Map ? collector['name'] as String? : null,
      collectorRelationship: collector is Map ? pickupRelationships[collector['relationship']] : null,
      officerName: officer is Map ? officer['fullName'] as String? ?? '' : '',
    );
  }

  bool get isDenied => result == 'denied';
  bool get isRelease => action == 'release';

  String? get reasonText {
    final value = reason;
    if (value == null || value.isEmpty) return null;
    const known = {
      'expired': 'Pickup pass expired',
      'not_yet_valid': 'Pickup pass not valid yet',
      'already_used': 'Pickup pass already used',
      'revoked': 'Pickup pass revoked',
      'invalid': 'Code not found',
      'forged_qr': 'Fake QR code',
      'wrong_organisation': 'QR from another school',
      'wrong_code_type': 'Not a school code',
      'student_not_active': 'Not enrolled',
      'student_absent': 'Marked absent',
      'already_released': 'Already left school',
      'pickup_pass_required': 'Needs a pickup pass',
    };
    return known[value] ?? _capitalize(value.replaceAll('_', ' '));
  }
}

/// The counters on a school home screen; which ones are filled depends on the role.
class SchoolDashboard {
  final Map<String, dynamic> _raw;

  const SchoolDashboard(this._raw);

  int count(String key) => (_raw[key] as num?)?.toInt() ?? 0;

  /// Teachers: their class, or null when the admin has not assigned one.
  String? get className {
    final schoolClass = _raw['class'];
    return schoolClass is Map ? schoolClass['name'] as String? : null;
  }

  /// Parents: their approved children with today's status.
  List<({int id, String fullName, String className, SchoolDayStatus today})> get children {
    final list = _raw['children'];
    if (list is! List) return const [];
    return list.whereType<Map<String, dynamic>>().map((child) {
      final schoolClass = child['class'];
      return (
        id: child['id'] as int,
        fullName: child['fullName'] as String? ?? '',
        className: schoolClass is Map ? schoolClass['name'] as String? ?? '' : '',
        today: SchoolDayStatus.fromJson(child['today']),
      );
    }).toList();
  }
}

/// A class, as the school admin sees it.
class SchoolClassInfo {
  final int id;
  final String name;
  final List<({int membershipId, String fullName})> teachers;
  final int studentCount;
  final int presentToday;
  final int absentToday;
  final int notMarkedToday;

  const SchoolClassInfo({
    required this.id,
    required this.name,
    required this.teachers,
    required this.studentCount,
    required this.presentToday,
    required this.absentToday,
    required this.notMarkedToday,
  });

  factory SchoolClassInfo.fromJson(Map<String, dynamic> json) {
    final teachers = json['teachers'];
    final today = json['today'] as Map<String, dynamic>? ?? const {};
    int n(String key) => (today[key] as num?)?.toInt() ?? 0;
    return SchoolClassInfo(
      id: json['id'] as int,
      name: json['name'] as String? ?? '',
      teachers: teachers is List
          ? teachers
              .whereType<Map<String, dynamic>>()
              .map((t) => (membershipId: t['membershipId'] as int, fullName: t['fullName'] as String? ?? ''))
              .toList()
          : const [],
      studentCount: (json['studentCount'] as num?)?.toInt() ?? 0,
      presentToday: n('present'),
      absentToday: n('absent'),
      notMarkedToday: n('notMarked'),
    );
  }
}

/// A teacher, parent or security officer at the school.
class SchoolMember {
  final int id;

  /// teacher, parent or school_security.
  final String role;
  final String roleLabel;

  /// pending, active, rejected or suspended.
  final String status;
  final String fullName;
  final String email;
  final String? phone;
  final int? classId;
  final String? className;
  final String? assignedGate;
  final String? shift;
  final int childrenCount;
  final DateTime? lastLoginAt;

  const SchoolMember({
    required this.id,
    required this.role,
    required this.roleLabel,
    required this.status,
    required this.fullName,
    required this.email,
    this.phone,
    this.classId,
    this.className,
    this.assignedGate,
    this.shift,
    this.childrenCount = 0,
    this.lastLoginAt,
  });

  factory SchoolMember.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>? ?? const {};
    final schoolClass = json['class'];
    return SchoolMember(
      id: json['id'] as int,
      role: json['role'] as String? ?? '',
      roleLabel: json['roleLabel'] as String? ?? '',
      status: json['status'] as String? ?? '',
      fullName: user['fullName'] as String? ?? '',
      email: user['email'] as String? ?? '',
      phone: user['phone'] as String?,
      classId: schoolClass is Map ? schoolClass['id'] as int? : null,
      className: schoolClass is Map ? schoolClass['name'] as String? : null,
      assignedGate: json['assignedGate'] as String?,
      shift: json['shift'] as String?,
      childrenCount: (json['childrenCount'] as num?)?.toInt() ?? 0,
      lastLoginAt: _date(user['lastLoginAt']),
    );
  }

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return parts.isEmpty ? '?' : parts[0][0].toUpperCase();
  }
}

/// A registration waiting for the school admin (from the approvals list).
class PendingMember {
  final int id;
  final String roleLabel;
  final String fullName;
  final String email;
  final String? phone;
  final String? className;
  final DateTime createdAt;

  const PendingMember({
    required this.id,
    required this.roleLabel,
    required this.fullName,
    required this.email,
    required this.createdAt,
    this.phone,
    this.className,
  });

  factory PendingMember.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>? ?? const {};
    final schoolClass = json['class'];
    return PendingMember(
      id: json['id'] as int,
      roleLabel: json['roleLabel'] as String? ?? '',
      fullName: user['fullName'] as String? ?? '',
      email: user['email'] as String? ?? '',
      phone: user['phone'] as String?,
      className: schoolClass is Map ? schoolClass['name'] as String? : null,
      createdAt: _date(json['createdAt']) ?? DateTime.now(),
    );
  }
}

/// A teacher's request to move class, waiting for the admin.
class ClassChangeRequest {
  final int membershipId;
  final String fullName;
  final String? from;
  final String? to;

  const ClassChangeRequest({required this.membershipId, required this.fullName, this.from, this.to});

  factory ClassChangeRequest.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>? ?? const {};
    String? className(Object? side) {
      if (side is! Map) return null;
      final schoolClass = side['class'];
      return schoolClass is Map ? schoolClass['name'] as String? : null;
    }

    return ClassChangeRequest(
      membershipId: json['membershipId'] as int,
      fullName: user['fullName'] as String? ?? '',
      from: className(json['current']),
      to: className(json['requested']),
    );
  }
}

/// The kinds of school alert.
const noticeCategories = {
  'general_info': 'General Information',
  'safety_alert': 'Safety Alert',
  'school_bus_delay': 'School Bus Delay',
  'weather_warning': 'Weather Warning',
};

/// An alert or notice sent to the whole school.
class SchoolNotice {
  final int id;
  final String category;
  final String title;
  final String message;
  final String postedBy;
  final DateTime createdAt;

  const SchoolNotice({
    required this.id,
    required this.category,
    required this.title,
    required this.message,
    required this.postedBy,
    required this.createdAt,
  });

  factory SchoolNotice.fromJson(Map<String, dynamic> json) => SchoolNotice(
        id: json['id'] as int,
        category: json['category'] as String? ?? 'general_info',
        title: json['title'] as String? ?? '',
        message: json['message'] as String? ?? '',
        postedBy: json['postedBy'] as String? ?? '',
        createdAt: _date(json['createdAt']) ?? DateTime.now(),
      );

  (IconData, Color) get look => switch (category) {
        'safety_alert' => (Icons.warning_amber_rounded, AppColors.error),
        'school_bus_delay' => (Icons.directions_bus_rounded, AppColors.pending),
        'weather_warning' => (Icons.thunderstorm_rounded, AppColors.pending),
        _ => (Icons.campaign_rounded, AppColors.brandRed),
      };
}
