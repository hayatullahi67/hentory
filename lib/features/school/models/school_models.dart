import 'package:flutter/material.dart';
import '../../../core/constants/enums.dart';

class StudentModel {
  final String id;
  final String name;
  final String classId;
  final String className;
  final String schoolId;
  final String parentId;
  final String parentName;
  final String parentPhone;
  final String pickupMode; // Authorized Pickup Only, Self Release, School Bus
  final String status; // Present, Absent, Not Checked In, Late
  final String? checkInTime;
  final String? checkOutTime;
  final String? photoUrl;

  const StudentModel({
    required this.id,
    required this.name,
    required this.classId,
    required this.className,
    required this.schoolId,
    required this.parentId,
    required this.parentName,
    required this.parentPhone,
    required this.pickupMode,
    required this.status,
    this.checkInTime,
    this.checkOutTime,
    this.photoUrl,
  });

  StudentModel copyWith({
    String? id,
    String? name,
    String? classId,
    String? className,
    String? schoolId,
    String? parentId,
    String? parentName,
    String? parentPhone,
    String? pickupMode,
    String? status,
    String? checkInTime,
    String? checkOutTime,
    String? photoUrl,
  }) {
    return StudentModel(
      id: id ?? this.id,
      name: name ?? this.name,
      classId: classId ?? this.classId,
      className: className ?? this.className,
      schoolId: schoolId ?? this.schoolId,
      parentId: parentId ?? this.parentId,
      parentName: parentName ?? this.parentName,
      parentPhone: parentPhone ?? this.parentPhone,
      pickupMode: pickupMode ?? this.pickupMode,
      status: status ?? this.status,
      checkInTime: checkInTime ?? this.checkInTime,
      checkOutTime: checkOutTime ?? this.checkOutTime,
      photoUrl: photoUrl ?? this.photoUrl,
    );
  }
}

class PickupPassModel {
  final String id;
  final String studentId;
  final String studentName;
  final String parentName;
  final String collectorName;
  final String collectorPhone;
  final String relationship;
  final String validDate;
  final String validTimeWindow;
  final String tokenCode;
  final AccountStatus status;

  const PickupPassModel({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.parentName,
    required this.collectorName,
    required this.collectorPhone,
    required this.relationship,
    required this.validDate,
    required this.validTimeWindow,
    required this.tokenCode,
    required this.status,
  });

  PickupPassModel copyWith({
    String? id,
    String? studentId,
    String? studentName,
    String? parentName,
    String? collectorName,
    String? collectorPhone,
    String? relationship,
    String? validDate,
    String? validTimeWindow,
    String? tokenCode,
    AccountStatus? status,
  }) {
    return PickupPassModel(
      id: id ?? this.id,
      studentId: studentId ?? this.studentId,
      studentName: studentName ?? this.studentName,
      parentName: parentName ?? this.parentName,
      collectorName: collectorName ?? this.collectorName,
      collectorPhone: collectorPhone ?? this.collectorPhone,
      relationship: relationship ?? this.relationship,
      validDate: validDate ?? this.validDate,
      validTimeWindow: validTimeWindow ?? this.validTimeWindow,
      tokenCode: tokenCode ?? this.tokenCode,
      status: status ?? this.status,
    );
  }
}

class TeacherModel {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String assignedClass;
  final AccountStatus status;

  const TeacherModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.assignedClass,
    required this.status,
  });

  TeacherModel copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    String? assignedClass,
    AccountStatus? status,
  }) {
    return TeacherModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      assignedClass: assignedClass ?? this.assignedClass,
      status: status ?? this.status,
    );
  }
}

class SchoolApprovalRequestModel {
  final String id;
  final String applicantName;
  final String roleType; // Teacher, Parent, Student
  final String targetClassOrChild;
  final String dateSubmitted;
  final AccountStatus status;

  const SchoolApprovalRequestModel({
    required this.id,
    required this.applicantName,
    required this.roleType,
    required this.targetClassOrChild,
    required this.dateSubmitted,
    required this.status,
  });

  SchoolApprovalRequestModel copyWith({
    String? id,
    String? applicantName,
    String? roleType,
    String? targetClassOrChild,
    String? dateSubmitted,
    AccountStatus? status,
  }) {
    return SchoolApprovalRequestModel(
      id: id ?? this.id,
      applicantName: applicantName ?? this.applicantName,
      roleType: roleType ?? this.roleType,
      targetClassOrChild: targetClassOrChild ?? this.targetClassOrChild,
      dateSubmitted: dateSubmitted ?? this.dateSubmitted,
      status: status ?? this.status,
    );
  }
}

class SchoolClassModel {
  final String id;
  final String name; // e.g. 'Primary 1', 'Primary 2', 'JSS 1'
  final String level; // 'Primary', 'Junior Secondary', 'Senior Secondary', 'Nursery'
  final String schoolId;
  final String teacherName;
  final int studentsCount;
  final int present;
  final int absent;

  const SchoolClassModel({
    required this.id,
    required this.name,
    this.level = 'Primary',
    this.schoolId = 'apex1',
    this.teacherName = 'Unassigned',
    this.studentsCount = 0,
    this.present = 0,
    this.absent = 0,
  });

  SchoolClassModel copyWith({
    String? id,
    String? name,
    String? level,
    String? schoolId,
    String? teacherName,
    int? studentsCount,
    int? present,
    int? absent,
  }) {
    return SchoolClassModel(
      id: id ?? this.id,
      name: name ?? this.name,
      level: level ?? this.level,
      schoolId: schoolId ?? this.schoolId,
      teacherName: teacherName ?? this.teacherName,
      studentsCount: studentsCount ?? this.studentsCount,
      present: present ?? this.present,
      absent: absent ?? this.absent,
    );
  }
}

class SchoolService extends ChangeNotifier {
  SchoolService._internal() {
    _initializeMockData();
  }

  static final SchoolService instance = SchoolService._internal();

  final List<StudentModel> _students = [];
  final List<PickupPassModel> _pickupPasses = [];
  final List<TeacherModel> _teachers = [];
  final List<SchoolApprovalRequestModel> _approvalRequests = [];
  final List<Map<String, String>> _gateLogs = [];
  final List<SchoolClassModel> _classes = [];

  List<StudentModel> get students => List.unmodifiable(_students);
  List<PickupPassModel> get pickupPasses => List.unmodifiable(_pickupPasses);
  List<TeacherModel> get teachers => List.unmodifiable(_teachers);
  List<SchoolApprovalRequestModel> get approvalRequests => List.unmodifiable(_approvalRequests);
  List<Map<String, String>> get gateLogs => List.unmodifiable(_gateLogs);
  List<SchoolClassModel> get classes => List.unmodifiable(_classes);

  void _initializeMockData() {
    // 1. Initial Students
    _students.addAll([
      const StudentModel(
        id: 'STU-DO-742',
        name: 'David Oladimeji',
        classId: 'p3',
        className: 'Primary 3',
        schoolId: 'apex1',
        parentId: 'parent1',
        parentName: 'Ola Oladimeji',
        parentPhone: '+234 803 111 2222',
        pickupMode: 'Authorized Pickup Only',
        status: 'Present',
        checkInTime: '7:42 AM',
      ),
      const StudentModel(
        id: 'STU-SO-810',
        name: 'Sarah Oladimeji',
        classId: 'p1',
        className: 'Primary 1',
        schoolId: 'apex1',
        parentId: 'parent1',
        parentName: 'Ola Oladimeji',
        parentPhone: '+234 803 111 2222',
        pickupMode: 'School Bus',
        status: 'Not Checked In',
      ),
      const StudentModel(
        id: 'STU-MB-395',
        name: 'Michael Benson',
        classId: 'p3',
        className: 'Primary 3',
        schoolId: 'apex1',
        parentId: 'parent2',
        parentName: 'Alice Benson',
        parentPhone: '+234 802 333 4444',
        pickupMode: 'Self Release',
        status: 'Present',
        checkInTime: '7:55 AM',
      ),
      const StudentModel(
        id: 'STU-EP-118',
        name: 'Esther Paul',
        classId: 'p3',
        className: 'Primary 3',
        schoolId: 'apex1',
        parentId: 'parent3',
        parentName: 'Paul Samuel',
        parentPhone: '+234 812 555 6666',
        pickupMode: 'Authorized Pickup Only',
        status: 'Absent',
      ),
    ]);

    // 2. Initial Pickup Passes
    _pickupPasses.addAll([
      const PickupPassModel(
        id: 'pk1',
        studentId: 'STU-DO-742',
        studentName: 'David Oladimeji',
        parentName: 'Ola Oladimeji',
        collectorName: 'Uncle John Doe',
        collectorPhone: '+234 803 999 1111',
        relationship: 'Uncle',
        validDate: 'Today',
        validTimeWindow: '2:30 PM - 4:30 PM',
        tokenCode: 'PKP402',
        status: AccountStatus.active,
      ),
    ]);

    // 3. Initial Teachers
    _teachers.addAll([
      const TeacherModel(
        id: 't1',
        name: 'Michael Johnson',
        email: 'michael@apex.com',
        phone: '+234 803 444 5555',
        assignedClass: 'Primary 3',
        status: AccountStatus.active,
      ),
    ]);

    // 4. Initial Approval Requests
    _approvalRequests.addAll([
      const SchoolApprovalRequestModel(
        id: 'req1',
        applicantName: 'Stella Adams',
        roleType: 'Teacher',
        targetClassOrChild: 'Primary 2 placement',
        dateSubmitted: '2026-08-24',
        status: AccountStatus.pending,
      ),
      const SchoolApprovalRequestModel(
        id: 'req2',
        applicantName: 'Ola Oladimeji',
        roleType: 'Parent',
        targetClassOrChild: 'Sarah Oladimeji (Primary 1)',
        dateSubmitted: '2026-08-23',
        status: AccountStatus.active, // Already active parent
      ),
      const SchoolApprovalRequestModel(
        id: 'req3',
        applicantName: 'Tunde Cole',
        roleType: 'Parent',
        targetClassOrChild: 'James Cole (Primary 3)',
        dateSubmitted: '2026-08-24',
        status: AccountStatus.pending,
      ),
      const SchoolApprovalRequestModel(
        id: 'req4',
        applicantName: 'Emeka Nwosu',
        roleType: 'Student',
        targetClassOrChild: 'Primary 3 enrollment',
        dateSubmitted: '2026-08-24',
        status: AccountStatus.pending,
      ),
    ]);

    // 5. Initial Gate Log entries
    _gateLogs.addAll([
      {
        'time': 'Yesterday 3:30 PM',
        'log': 'David Oladimeji picked up by Uncle John Doe (Verified by Officer Mike Johnson)',
        'type': 'release',
      },
      {
        'time': '7:42 AM',
        'log': 'David Oladimeji checked in at Front Gate (Verified by Officer Mike Johnson)',
        'type': 'arrival',
      },
      {
        'time': '7:55 AM',
        'log': 'Michael Benson checked in at Front Gate (Verified by Officer Mike Johnson)',
        'type': 'arrival',
      },
    ]);

    // 6. Initial Classes
    _classes.addAll([
      const SchoolClassModel(
        id: 'cls_p1',
        name: 'Primary 1',
        level: 'Primary',
        teacherName: 'Stella Adams',
        studentsCount: 28,
        present: 24,
        absent: 4,
      ),
      const SchoolClassModel(
        id: 'cls_p2',
        name: 'Primary 2',
        level: 'Primary',
        teacherName: 'David Osei',
        studentsCount: 30,
        present: 28,
        absent: 2,
      ),
      const SchoolClassModel(
        id: 'cls_p3',
        name: 'Primary 3',
        level: 'Primary',
        teacherName: 'Michael Johnson',
        studentsCount: 32,
        present: 29,
        absent: 3,
      ),
      const SchoolClassModel(
        id: 'cls_p4',
        name: 'Primary 4',
        level: 'Primary',
        teacherName: 'Unassigned',
        studentsCount: 26,
        present: 25,
        absent: 1,
      ),
      const SchoolClassModel(
        id: 'cls_p5',
        name: 'Primary 5',
        level: 'Primary',
        teacherName: 'Unassigned',
        studentsCount: 27,
        present: 24,
        absent: 3,
      ),
      const SchoolClassModel(
        id: 'cls_p6',
        name: 'Primary 6',
        level: 'Primary',
        teacherName: 'Unassigned',
        studentsCount: 25,
        present: 23,
        absent: 2,
      ),
      const SchoolClassModel(
        id: 'cls_j1',
        name: 'JSS 1',
        level: 'Junior Secondary',
        teacherName: 'Grace Bello',
        studentsCount: 34,
        present: 31,
        absent: 3,
      ),
      const SchoolClassModel(
        id: 'cls_j2',
        name: 'JSS 2',
        level: 'Junior Secondary',
        teacherName: 'Unassigned',
        studentsCount: 31,
        present: 30,
        absent: 1,
      ),
      const SchoolClassModel(
        id: 'cls_j3',
        name: 'JSS 3',
        level: 'Junior Secondary',
        teacherName: 'Unassigned',
        studentsCount: 29,
        present: 27,
        absent: 2,
      ),
    ]);
  }

  // --- ACTIONS ---

  void addStudent(StudentModel student) {
    _students.add(student);
    
    // Add pending request for validation
    _approvalRequests.insert(0, SchoolApprovalRequestModel(
      id: 'req_${DateTime.now().millisecondsSinceEpoch}',
      applicantName: student.parentName,
      roleType: 'Student',
      targetClassOrChild: '${student.name} (${student.className})',
      dateSubmitted: 'Just Now',
      status: AccountStatus.pending,
    ));
    
    notifyListeners();
  }

  void addPickupPass(PickupPassModel pass) {
    _pickupPasses.insert(0, pass);
    notifyListeners();
  }

  void updateAttendance(String studentId, String newStatus, {String? time}) {
    final index = _students.indexWhere((s) => s.id == studentId);
    if (index != -1) {
      final s = _students[index];
      String? checkIn = s.checkInTime;
      String? checkOut = s.checkOutTime;

      if (newStatus == 'Present' || newStatus == 'Late') {
        checkIn = time ?? '07:45 AM';
      } else if (newStatus == 'Absent') {
        checkIn = null;
        checkOut = null;
      }

      _students[index] = s.copyWith(
        status: newStatus,
        checkInTime: checkIn,
        checkOutTime: checkOut,
      );

      // Log this entry
      _gateLogs.insert(0, {
        'time': 'Just Now',
        'log': '${s.name} attendance updated to $newStatus by Teacher.',
        'type': newStatus == 'Absent' ? 'absence' : 'arrival',
      });

      notifyListeners();
    }
  }

  void approveRequest(String id) {
    final index = _approvalRequests.indexWhere((r) => r.id == id);
    if (index != -1) {
      final req = _approvalRequests[index];
      _approvalRequests[index] = req.copyWith(status: AccountStatus.active);

      // If it is a student request, find that student and mark as present or default status
      if (req.roleType == 'Student') {
        // Find matching student name in roster and activate/approve relationship
        final cleanName = req.targetClassOrChild.split('(').first.trim();
        final studentIndex = _students.indexWhere((s) => s.name == cleanName);
        if (studentIndex != -1) {
          // Relate or activate relationship
        }
      }

      // Log the admin activation
      _gateLogs.insert(0, {
        'time': 'Just Now',
        'log': '${req.applicantName} (${req.roleType}) registration approved by Admin.',
        'type': 'activation',
      });

      notifyListeners();
    }
  }

  void rejectRequest(String id) {
    final index = _approvalRequests.indexWhere((r) => r.id == id);
    if (index != -1) {
      _approvalRequests[index] = _approvalRequests[index].copyWith(status: AccountStatus.rejected);
      notifyListeners();
    }
  }

  void releaseStudent(String studentId, String collectorName, String relationship) {
    final index = _students.indexWhere((s) => s.id == studentId);
    if (index != -1) {
      final s = _students[index];
      _students[index] = s.copyWith(
        status: 'Not Checked In',
        checkOutTime: 'Just Now',
      );
      
      // Log the release activity
      _gateLogs.insert(0, {
        'time': 'Just Now',
        'log': '${s.name} picked up by $collectorName ($relationship) | Verified by Officer Mike Johnson',
        'type': 'release',
      });
      
      notifyListeners();
    }
  }

  // --- CLASS MANAGEMENT ACTIONS ---

  void addClass(SchoolClassModel schoolClass) {
    if (!_classes.any((c) => c.name.toLowerCase() == schoolClass.name.toLowerCase())) {
      _classes.add(schoolClass);
      notifyListeners();
    }
  }

  void addClassesBulk(List<String> classNames, {String level = 'General'}) {
    final now = DateTime.now().millisecondsSinceEpoch;
    int counter = 0;
    for (final name in classNames) {
      final trimmed = name.trim();
      if (trimmed.isNotEmpty && !_classes.any((c) => c.name.toLowerCase() == trimmed.toLowerCase())) {
        counter++;
        _classes.add(SchoolClassModel(
          id: 'cls_${now}_$counter',
          name: trimmed,
          level: level,
          teacherName: 'Unassigned',
        ));
      }
    }
    notifyListeners();
  }

  void deleteClass(String id) {
    _classes.removeWhere((c) => c.id == id);
    notifyListeners();
  }

  void updateClass(SchoolClassModel updatedClass) {
    final index = _classes.indexWhere((c) => c.id == updatedClass.id);
    if (index != -1) {
      _classes[index] = updatedClass;
      notifyListeners();
    }
  }
}
