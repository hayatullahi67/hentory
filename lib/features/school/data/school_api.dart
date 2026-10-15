import 'dart:typed_data';

import '../../../core/api/api.dart';
import 'school_models.dart';

/// Every school call to the backend. The school is always the one in the
/// signed-in account; nothing here sends it.
class SchoolApi {
  SchoolApi._();

  static final SchoolApi instance = SchoolApi._();

  final ApiClient _api = ApiClient.instance;

  Paged<T> _paged<T>(Map<String, dynamic> reply, String key, T Function(Map<String, dynamic>) build) {
    final list = reply[key];
    return Paged(
      items: list is List ? list.whereType<Map<String, dynamic>>().map(build).toList() : <T>[],
      total: (reply['total'] as num?)?.toInt() ?? 0,
      page: (reply['page'] as num?)?.toInt() ?? 1,
      pageSize: (reply['pageSize'] as num?)?.toInt() ?? 20,
    );
  }

  List<T> _list<T>(Object? list, T Function(Map<String, dynamic>) build) =>
      list is List ? list.whereType<Map<String, dynamic>>().map(build).toList() : <T>[];

  Student _student(Map<String, dynamic> reply) => Student.fromJson(reply['student'] as Map<String, dynamic>);

  // ---------------------------------------------------------------------------
  // Everyone at the school
  // ---------------------------------------------------------------------------

  Future<SchoolDashboard> dashboard() async => SchoolDashboard(await _api.get('/api/school/dashboard'));

  /// Admin and security see every student; a teacher sees their class; a parent their children.
  /// [status]: pending, active, rejected or withdrawn.
  Future<Paged<Student>> students({String? status, int? classId, String? search, int page = 1}) async {
    final reply = await _api.get('/api/school/students', query: {'status': status, 'classId': classId, 'search': search, 'page': page});
    return _paged(reply, 'students', Student.fromJson);
  }

  Future<Student> student(int id) async => _student(await _api.get('/api/school/students/$id'));

  Future<Paged<SchoolGateLogEntry>> logs({String? action, String? result, String? date, String? search, int page = 1}) async {
    final reply = await _api.get(
      '/api/school/logs',
      query: {'action': action, 'result': result, 'date': date, 'search': search, 'page': page},
    );
    return _paged(reply, 'logs', SchoolGateLogEntry.fromJson);
  }

  Future<Paged<SchoolNotice>> notices({String? category, int page = 1}) async {
    final reply = await _api.get('/api/school/notices', query: {'category': category, 'page': page});
    return _paged(reply, 'notices', SchoolNotice.fromJson);
  }

  /// Teachers and the admin. Everyone at the school is notified.
  Future<void> postNotice({required String category, String? title, required String message}) => _api.post('/api/school/notices', body: {
        'category': category,
        if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
        'message': message.trim(),
      });

  /// The admin, or the teacher who posted it.
  Future<void> deleteNotice(int id) => _api.delete('/api/school/notices/$id');

  // ---------------------------------------------------------------------------
  // Students (parents and the admin)
  // ---------------------------------------------------------------------------

  /// A parent's child waits for the admin; a student the admin adds is active at once.
  Future<Student> enrol({required String fullName, required int classId, required ReleaseMode releaseMode, int? parentMembershipId}) async {
    final reply = await _api.post('/api/school/students', body: {
      'fullName': fullName.trim(),
      'classId': classId,
      'releaseMode': releaseMode.key,
      'parentMembershipId': ?parentMembershipId,
    });
    return _student(reply);
  }

  /// A parent may change only how the child leaves; the admin may also rename or move class.
  Future<Student> updateStudent(int id, {String? fullName, int? classId, ReleaseMode? releaseMode}) async {
    final reply = await _api.patch('/api/school/students/$id', body: {
      if (fullName != null) 'fullName': fullName.trim(),
      'classId': ?classId,
      if (releaseMode != null) 'releaseMode': releaseMode.key,
    });
    return _student(reply);
  }

  Future<Student> uploadStudentPhoto(int id, Uint8List bytes, String fileName) async =>
      _student(await _api.uploadPhoto('/api/school/students/$id/photo', bytes: bytes, fileName: fileName));

  Future<Student> removeStudentPhoto(int id) async => _student(await _api.delete('/api/school/students/$id/photo'));

  /// The last 30 days unless [from] and [to] (YYYY-MM-DD) are given.
  Future<AttendanceHistory> attendanceHistory(int studentId, {String? from, String? to}) async =>
      AttendanceHistory.fromJson(await _api.get('/api/school/students/$studentId/attendance', query: {'from': from, 'to': to}));

  // ---------------------------------------------------------------------------
  // Attendance (teachers and the admin)
  // ---------------------------------------------------------------------------

  /// A class list with each student's status for the day. A teacher gets their own class.
  Future<ClassRoster> roster({int? classId, String? date}) async =>
      ClassRoster.fromJson(await _api.get('/api/school/attendance', query: {'classId': classId, 'date': date}));

  /// Marks today's attendance. [records] maps a student to present, late or absent.
  Future<int> markAttendance(Map<int, String> records) async {
    final reply = await _api.post('/api/school/attendance', body: {
      'records': [
        for (final entry in records.entries) {'studentId': entry.key, 'status': entry.value},
      ],
    });
    return (reply['marked'] as num?)?.toInt() ?? records.length;
  }

  // ---------------------------------------------------------------------------
  // Pickup passes
  // ---------------------------------------------------------------------------

  Future<PickupPass> createPickupPass({
    required int studentId,
    required String collectorName,
    required String collectorPhone,
    required String relationship,
    String? notes,
    required DateTime validFrom,
    required DateTime validTo,
  }) async {
    final reply = await _api.post('/api/school/pickup-passes', body: {
      'studentId': studentId,
      'collectorName': collectorName.trim(),
      'collectorPhone': collectorPhone.trim(),
      'relationship': relationship,
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      'validFrom': validFrom.toUtc().toIso8601String(),
      'validTo': validTo.toUtc().toIso8601String(),
    });
    return PickupPass.fromJson(reply['pickupPass'] as Map<String, dynamic>);
  }

  /// [status]: active, expired, used or revoked.
  Future<Paged<PickupPass>> pickupPasses({String? status, int? studentId, int page = 1}) async {
    final reply = await _api.get('/api/school/pickup-passes', query: {'status': status, 'studentId': studentId, 'page': page});
    return _paged(reply, 'pickupPasses', PickupPass.fromJson);
  }

  Future<PickupPass> revokePickupPass(int id) async {
    final reply = await _api.post('/api/school/pickup-passes/$id/revoke');
    return PickupPass.fromJson(reply['pickupPass'] as Map<String, dynamic>);
  }

  // ---------------------------------------------------------------------------
  // The school gate (security officers)
  // ---------------------------------------------------------------------------

  Future<SchoolGateLookup> lookup(String code) async =>
      SchoolGateLookup.fromJson(await _api.post('/api/school/gate/lookup', body: {'code': code.trim()}));

  Future<String> checkIn(int studentId) async {
    final reply = await _api.post('/api/school/gate/students/$studentId/check-in');
    return reply['message'] as String? ?? 'Checked in.';
  }

  /// Without a pickup pass only for children who may leave alone or by bus.
  Future<String> release(int studentId, {int? pickupPassId}) async {
    final reply = await _api.post('/api/school/gate/students/$studentId/release', body: {'pickupPassId': ?pickupPassId});
    return reply['message'] as String? ?? 'Released.';
  }

  Future<String> denyPickup(int passId, {String? reason}) async {
    final reply = await _api.post(
      '/api/school/gate/pickup-passes/$passId/deny',
      body: {if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim()},
    );
    return reply['message'] as String? ?? 'Pickup refused.';
  }

  // ---------------------------------------------------------------------------
  // School admin
  // ---------------------------------------------------------------------------

  Future<List<SchoolClassInfo>> classes() async => _list((await _api.get('/api/school-admin/classes'))['classes'], SchoolClassInfo.fromJson);

  /// Returns how many were added and how many already existed.
  Future<(int added, int skipped)> addClasses(List<String> names) async {
    final reply = await _api.post('/api/school-admin/classes', body: {'classes': names});
    return ((reply['added'] as num?)?.toInt() ?? 0, (reply['skipped'] as num?)?.toInt() ?? 0);
  }

  Future<void> renameClass(int id, String name) => _api.patch('/api/school-admin/classes/$id', body: {'name': name.trim()});

  Future<void> deleteClass(int id) => _api.delete('/api/school-admin/classes/$id');

  /// [status]: active (approve), rejected or withdrawn. The parent is told.
  Future<void> setStudentStatus(int id, String status) => _api.patch('/api/school-admin/students/$id/status', body: {'status': status});

  /// [role]: teacher, parent or school_security.
  Future<Paged<SchoolMember>> members({String? role, String? status, int? classId, String? search, int page = 1}) async {
    final reply = await _api.get(
      '/api/school-admin/members',
      query: {'role': role, 'status': status, 'classId': classId, 'search': search, 'page': page},
    );
    return _paged(reply, 'members', SchoolMember.fromJson);
  }

  Future<void> assignTeacher(int membershipId, int classId) =>
      _api.patch('/api/school-admin/teachers/$membershipId', body: {'classId': classId});

  /// Send an empty text to clear the gate or shift.
  Future<void> postSecurity(int membershipId, {String? gate, String? shift}) => _api.patch('/api/school-admin/security/$membershipId', body: {
        if (gate != null) 'assignedGate': gate.trim().isEmpty ? null : gate.trim(),
        if (shift != null) 'shift': shift.trim().isEmpty ? null : shift.trim(),
      });

  /// Creates a teacher, parent or security officer with a starting password.
  Future<void> createUser(Map<String, dynamic> body) => _api.post('/api/school-admin/users', body: body);

  Future<List<PendingMember>> pendingRegistrations() async =>
      _list((await _api.get('/api/memberships/organization', query: {'status': 'pending'}))['memberships'], PendingMember.fromJson);

  /// [status]: active (approve), rejected or suspended.
  Future<void> reviewRegistration(int membershipId, String status) =>
      _api.patch('/api/memberships/organization/$membershipId', body: {'status': status});

  Future<List<ClassChangeRequest>> classChangeRequests() async =>
      _list((await _api.get('/api/memberships/organization/change-requests'))['changeRequests'], ClassChangeRequest.fromJson);

  Future<void> decideClassChange(int membershipId, {required bool approve}) =>
      _api.patch('/api/memberships/organization/$membershipId/change-request', body: {'decision': approve ? 'approve' : 'reject'});
}
