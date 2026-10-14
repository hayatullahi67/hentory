import 'package:flutter/material.dart';
import '../../../core/constants/enums.dart';

class OrganizationModel {
  final String id;
  final String name;
  final String type; // Estate, School, Event
  final String location;
  final String adminName;
  final String adminEmail;
  final String adminPhone;
  final int memberCount;
  final AccountStatus status; // active, pending, suspended
  final String createdAt;

  const OrganizationModel({
    required this.id,
    required this.name,
    required this.type,
    required this.location,
    required this.adminName,
    this.adminEmail = '',
    this.adminPhone = '',
    required this.memberCount,
    required this.status,
    required this.createdAt,
  });

  OrganizationModel copyWith({
    String? id,
    String? name,
    String? type,
    String? location,
    String? adminName,
    String? adminEmail,
    String? adminPhone,
    int? memberCount,
    AccountStatus? status,
    String? createdAt,
  }) {
    return OrganizationModel(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      location: location ?? this.location,
      adminName: adminName ?? this.adminName,
      adminEmail: adminEmail ?? this.adminEmail,
      adminPhone: adminPhone ?? this.adminPhone,
      memberCount: memberCount ?? this.memberCount,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class GlobalUserModel {
  final String id;
  final String fullName;
  final String email;
  final String phone;
  final UserRole role;
  final String organizationName;
  final AccountStatus status; // active, suspended, pending, rejected
  final String lastActive;

  const GlobalUserModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.role,
    required this.organizationName,
    required this.status,
    required this.lastActive,
  });

  GlobalUserModel copyWith({
    String? id,
    String? fullName,
    String? email,
    String? phone,
    UserRole? role,
    String? organizationName,
    AccountStatus? status,
    String? lastActive,
  }) {
    return GlobalUserModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      organizationName: organizationName ?? this.organizationName,
      status: status ?? this.status,
      lastActive: lastActive ?? this.lastActive,
    );
  }
}

class AuditLogModel {
  final String id;
  final String who;
  final String action;
  final String targetEntity;
  final String location;
  final String timestamp;
  final String result; // SUCCESS, DENIED
  final Map<String, String> metadata;

  const AuditLogModel({
    required this.id,
    required this.who,
    required this.action,
    required this.targetEntity,
    required this.location,
    required this.timestamp,
    required this.result,
    required this.metadata,
  });
}

class SuperAdminService extends ChangeNotifier {
  SuperAdminService._internal() {
    _initializeMockData();
  }

  static final SuperAdminService instance = SuperAdminService._internal();

  final List<OrganizationModel> _organizations = [];
  final List<GlobalUserModel> _users = [];
  final List<AuditLogModel> _logs = [];

  List<OrganizationModel> get organizations => List.unmodifiable(_organizations);
  List<GlobalUserModel> get users => List.unmodifiable(_users);
  List<AuditLogModel> get logs => List.unmodifiable(_logs);

  void _initializeMockData() {
    // 1. Initial Organizations (Estates, Schools, Events)
    _organizations.addAll([
      const OrganizationModel(
        id: 'org1',
        name: 'Emerald Court Estate',
        type: 'Estate',
        location: 'Lekki Phase 1, Lagos',
        adminName: 'Sarah Jenkins',
        adminEmail: 'sarah.j@passpoint.com',
        adminPhone: '+234 803 123 4567',
        memberCount: 142,
        status: AccountStatus.active,
        createdAt: '2026-01-10',
      ),
      const OrganizationModel(
        id: 'org2',
        name: 'Apex Academy',
        type: 'School',
        location: 'Victoria Island, Lagos',
        adminName: 'Stella Adams',
        adminEmail: 'stella@apex.com',
        adminPhone: '+234 802 333 4444',
        memberCount: 1250,
        status: AccountStatus.active,
        createdAt: '2026-02-05',
      ),
      const OrganizationModel(
        id: 'org3',
        name: 'Lagos Tech Summit 2026',
        type: 'Event',
        location: 'Eko Hotels Ballroom, VI',
        adminName: 'David Vance',
        adminEmail: 'david@techfest.org',
        adminPhone: '+234 805 999 8888',
        memberCount: 350,
        status: AccountStatus.active,
        createdAt: '2026-08-20',
      ),
      const OrganizationModel(
        id: 'org4',
        name: 'Greenwood Heights Estate',
        type: 'Estate',
        location: 'Ikeja GRA, Lagos',
        adminName: 'Adeleke Balogun',
        adminEmail: 'adeleke@greenwood.com',
        adminPhone: '+234 801 222 3333',
        memberCount: 88,
        status: AccountStatus.pending,
        createdAt: '2026-09-15',
      ),
      const OrganizationModel(
        id: 'org5',
        name: 'Brookside School',
        type: 'School',
        location: 'Ikoyi, Lagos',
        adminName: 'Jane Smith',
        adminEmail: 'jane@brookside.edu',
        adminPhone: '+234 806 444 5555',
        memberCount: 420,
        status: AccountStatus.pending,
        createdAt: '2026-09-18',
      ),
      const OrganizationModel(
        id: 'org6',
        name: 'Global AI Expo 2026',
        type: 'Event',
        location: 'Landmark Centre, VI',
        adminName: 'Chidi Obi',
        adminEmail: 'chidi@aiexpo.com',
        adminPhone: '+234 807 777 6666',
        memberCount: 200,
        status: AccountStatus.pending,
        createdAt: '2026-09-19',
      ),
    ]);

    // 2. Initial Users across Organizations & Roles
    _users.addAll([
      // Emerald Court Estate
      const GlobalUserModel(
        id: 'u1',
        fullName: 'Sarah Jenkins',
        email: 'sarah.j@passpoint.com',
        phone: '+234 803 123 4567',
        role: UserRole.estateAdmin,
        organizationName: 'Emerald Court Estate',
        status: AccountStatus.active,
        lastActive: '10 mins ago',
      ),
      const GlobalUserModel(
        id: 'u2',
        fullName: 'Ola Oladimeji',
        email: 'ola@passpoint.com',
        phone: '+234 803 111 2222',
        role: UserRole.resident,
        organizationName: 'Emerald Court Estate',
        status: AccountStatus.active,
        lastActive: 'Just Now',
      ),
      const GlobalUserModel(
        id: 'u3',
        fullName: 'Officer Mike Johnson',
        email: 'mike@security.com',
        phone: '+234 703 555 6666',
        role: UserRole.estateSecurity,
        organizationName: 'Emerald Court Estate',
        status: AccountStatus.active,
        lastActive: '5 mins ago',
      ),
      const GlobalUserModel(
        id: 'u4',
        fullName: 'Chioma Eze',
        email: 'chioma@gmail.com',
        phone: '+234 802 111 9999',
        role: UserRole.resident,
        organizationName: 'Emerald Court Estate',
        status: AccountStatus.active,
        lastActive: '3 hours ago',
      ),

      // Apex Academy
      const GlobalUserModel(
        id: 'u5',
        fullName: 'Stella Adams',
        email: 'stella@apex.com',
        phone: '+234 802 333 4444',
        role: UserRole.schoolAdmin,
        organizationName: 'Apex Academy',
        status: AccountStatus.active,
        lastActive: '1 hour ago',
      ),
      const GlobalUserModel(
        id: 'u6',
        fullName: 'Mr. Michael Johnson',
        email: 'michael@apex.com',
        phone: '+234 803 444 5555',
        role: UserRole.teacher,
        organizationName: 'Apex Academy',
        status: AccountStatus.active,
        lastActive: '4 hours ago',
      ),
      const GlobalUserModel(
        id: 'u7',
        fullName: 'Tunde Cole',
        email: 'tunde@gmail.com',
        phone: '+234 809 321 4321',
        role: UserRole.parent,
        organizationName: 'Apex Academy',
        status: AccountStatus.active,
        lastActive: '2 days ago',
      ),
      const GlobalUserModel(
        id: 'u8',
        fullName: 'Officer David Adeleke',
        email: 'david.sec@apex.com',
        phone: '+234 812 888 7777',
        role: UserRole.schoolSecurity,
        organizationName: 'Apex Academy',
        status: AccountStatus.active,
        lastActive: '20 mins ago',
      ),

      // Lagos Tech Summit 2026
      const GlobalUserModel(
        id: 'u9',
        fullName: 'David Vance',
        email: 'david@techfest.org',
        phone: '+234 805 999 8888',
        role: UserRole.eventOrganizer,
        organizationName: 'Lagos Tech Summit 2026',
        status: AccountStatus.active,
        lastActive: '12 mins ago',
      ),
      const GlobalUserModel(
        id: 'u10',
        fullName: 'Officer Sam Okon',
        email: 'sam.sec@techfest.org',
        phone: '+234 705 666 5555',
        role: UserRole.eventSecurity,
        organizationName: 'Lagos Tech Summit 2026',
        status: AccountStatus.active,
        lastActive: '30 mins ago',
      ),

      // Greenwood Heights Estate (Pending Admin & Members)
      const GlobalUserModel(
        id: 'u11',
        fullName: 'Adeleke Balogun',
        email: 'adeleke@greenwood.com',
        phone: '+234 801 222 3333',
        role: UserRole.estateAdmin,
        organizationName: 'Greenwood Heights Estate',
        status: AccountStatus.pending,
        lastActive: 'Yesterday',
      ),
      const GlobalUserModel(
        id: 'u12',
        fullName: 'Bimbo Thomas',
        email: 'bimbo@greenwood.com',
        phone: '+234 803 777 8888',
        role: UserRole.resident,
        organizationName: 'Greenwood Heights Estate',
        status: AccountStatus.pending,
        lastActive: 'Yesterday',
      ),

      // Brookside School (Pending Admin & Members)
      const GlobalUserModel(
        id: 'u13',
        fullName: 'Jane Smith',
        email: 'jane@brookside.edu',
        phone: '+234 806 444 5555',
        role: UserRole.schoolAdmin,
        organizationName: 'Brookside School',
        status: AccountStatus.pending,
        lastActive: '3 days ago',
      ),
      const GlobalUserModel(
        id: 'u14',
        fullName: 'Kolawole Daniel',
        email: 'kola@brookside.edu',
        phone: '+234 808 111 0000',
        role: UserRole.teacher,
        organizationName: 'Brookside School',
        status: AccountStatus.pending,
        lastActive: '3 days ago',
      ),

      // Global AI Expo 2026 (Pending Admin & Members)
      const GlobalUserModel(
        id: 'u15',
        fullName: 'Chidi Obi',
        email: 'chidi@aiexpo.com',
        phone: '+234 807 777 6666',
        role: UserRole.eventOrganizer,
        organizationName: 'Global AI Expo 2026',
        status: AccountStatus.pending,
        lastActive: '5 hours ago',
      ),
    ]);

    // 3. Initial Audit Logs
    _logs.addAll([
      const AuditLogModel(
        id: 'log1',
        who: 'Officer Mike Johnson',
        action: 'Visitor Scanned Pass Verified',
        targetEntity: 'John Doe (Visitor)',
        location: 'Emerald Court Estate Main Gate',
        timestamp: '09:42 AM',
        result: 'SUCCESS',
        metadata: {'Gate': 'Main Gate A', 'Method': 'QR Scan'},
      ),
      const AuditLogModel(
        id: 'log2',
        who: 'Officer David Adeleke',
        action: 'Student Arrival Registered',
        targetEntity: 'David Oladimeji (Student)',
        location: 'Apex Academy Gatehouse',
        timestamp: '09:43 AM',
        result: 'SUCCESS',
        metadata: {'Gate': 'Front Gate', 'Method': 'QR Scan'},
      ),
      const AuditLogModel(
        id: 'log3',
        who: 'Officer Sam Okon',
        action: 'Event Invitation Checked In',
        targetEntity: 'Sarah Jenkins (Guest)',
        location: 'Lagos Tech Summit 2026 Entry',
        timestamp: '09:45 AM',
        result: 'SUCCESS',
        metadata: {'Category': 'VIP', 'Method': 'Manual Code'},
      ),
      const AuditLogModel(
        id: 'log4',
        who: 'Super Admin',
        action: 'Dashboard Admin Activated',
        targetEntity: 'Apex Academy (Stella Adams)',
        location: 'Platform Oversight Console',
        timestamp: '09:47 AM',
        result: 'SUCCESS',
        metadata: {'Change': 'PENDING -> ACTIVE', 'Type': 'School'},
      ),
    ]);
  }

  // --- HIERARCHY & ACTIVATION HELPERS ---

  bool isOrganizationActivated(String orgName) {
    if (orgName.isEmpty) return true;
    final clean = orgName.toLowerCase().trim();
    final org = _organizations.firstWhere(
      (o) => o.name.toLowerCase().trim() == clean || o.id == orgName,
      orElse: () => OrganizationModel(
        id: '',
        name: orgName,
        type: 'Other',
        location: '',
        adminName: '',
        memberCount: 0,
        status: AccountStatus.active,
        createdAt: '',
      ),
    );
    return org.status == AccountStatus.active;
  }

  void setOrganizationStatus(String orgId, AccountStatus nextStatus) {
    final index = _organizations.indexWhere((o) => o.id == orgId);
    if (index != -1) {
      final org = _organizations[index];
      _organizations[index] = org.copyWith(status: nextStatus);

      // Also update the admin user's status in the global users roster
      final userIndex = _users.indexWhere(
        (u) =>
            u.organizationName.toLowerCase() == org.name.toLowerCase() &&
            (u.role == UserRole.estateAdmin ||
                u.role == UserRole.schoolAdmin ||
                u.role == UserRole.eventOrganizer),
      );
      if (userIndex != -1) {
        _users[userIndex] = _users[userIndex].copyWith(status: nextStatus);
      }

      // Log action to audit trail
      _logs.insert(
        0,
        AuditLogModel(
          id: 'log_${DateTime.now().millisecondsSinceEpoch}',
          who: 'Super Admin',
          action: nextStatus == AccountStatus.active
              ? 'Dashboard Admin Activated'
              : (nextStatus == AccountStatus.suspended
                  ? 'Dashboard Admin Suspended'
                  : 'Dashboard Admin Status Changed'),
          targetEntity: '${org.name} (${org.adminName})',
          location: 'Platform Oversight Panel',
          timestamp: 'Just Now',
          result: 'SUCCESS',
          metadata: {
            'Change': '${org.status.name.toUpperCase()} -> ${nextStatus.name.toUpperCase()}',
            'Type': org.type,
            'Admin': org.adminName,
          },
        ),
      );

      notifyListeners();
    }
  }

  void toggleOrganizationStatus(String orgId) {
    final index = _organizations.indexWhere((o) => o.id == orgId);
    if (index != -1) {
      final org = _organizations[index];
      final nextStatus = org.status == AccountStatus.active
          ? AccountStatus.suspended
          : AccountStatus.active;
      setOrganizationStatus(orgId, nextStatus);
    }
  }

  void registerNewOrganization({
    required String name,
    required String type,
    required String location,
    required String adminName,
    String adminEmail = '',
    String adminPhone = '',
  }) {
    final newOrg = OrganizationModel(
      id: 'org_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      type: type,
      location: location,
      adminName: adminName,
      adminEmail: adminEmail,
      adminPhone: adminPhone,
      memberCount: 1,
      status: AccountStatus.pending, // Newly registered orgs require Super Admin activation!
      createdAt: 'Today',
    );
    _organizations.insert(0, newOrg);
    notifyListeners();
  }

  List<GlobalUserModel> getMembersForOrganization(String orgName) {
    final clean = orgName.toLowerCase().trim();
    return _users
        .where((u) => u.organizationName.toLowerCase().trim() == clean)
        .toList();
  }

  Map<UserRole, int> getRoleBreakdownForOrganization(String orgName) {
    final map = <UserRole, int>{};
    final clean = orgName.toLowerCase().trim();
    for (final user in _users.where((u) => u.organizationName.toLowerCase().trim() == clean)) {
      map[user.role] = (map[user.role] ?? 0) + 1;
    }
    return map;
  }

  void toggleUserStatus(String userId) {
    final index = _users.indexWhere((u) => u.id == userId);
    if (index != -1) {
      final user = _users[index];
      final nextStatus = user.status == AccountStatus.active
          ? AccountStatus.suspended
          : AccountStatus.active;

      _users[index] = user.copyWith(status: nextStatus);

      // Log action
      _logs.insert(
        0,
        AuditLogModel(
          id: 'log_${DateTime.now().millisecondsSinceEpoch}',
          who: 'Super Admin',
          action: 'User Account Status Toggled',
          targetEntity: '${user.fullName} (${user.role.name})',
          location: 'Global Oversight Panel',
          timestamp: 'Just Now',
          result: 'SUCCESS',
          metadata: {
            'Change': '${user.status.name.toUpperCase()} -> ${nextStatus.name.toUpperCase()}',
            'User ID': userId,
          },
        ),
      );

      notifyListeners();
    }
  }

  void addAuditLog(AuditLogModel log) {
    _logs.insert(0, log);
    notifyListeners();
  }
}
