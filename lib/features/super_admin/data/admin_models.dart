import 'package:flutter/material.dart';
import '../../../core/constants/enums.dart';
import '../../../core/models/account_models.dart';
import '../../../core/theme/app_colors.dart';

export '../../../core/models/paged.dart';

DateTime? _date(Object? value) => value is String ? DateTime.tryParse(value)?.toLocal() : null;

OrganizationType _type(Object? value) =>
    OrganizationType.values.firstWhere((t) => t.name == value, orElse: () => OrganizationType.estate);

String capitalize(String value) => value.isEmpty ? value : value[0].toUpperCase() + value.substring(1);

/// The colour of a status word (active, pending, suspended, rejected).
Color statusColor(String status) => switch (status) {
      'active' => AppColors.success,
      'pending' => AppColors.pending,
      _ => AppColors.error,
    };

/// Counts for one organisation type on the platform.
class TypeCounts {
  final int total;
  final int active;
  final int pending;
  final int suspended;

  const TypeCounts({required this.total, required this.active, required this.pending, required this.suspended});

  factory TypeCounts.fromJson(Object? json) {
    final map = json is Map ? json : const {};
    int n(String key) => (map[key] as num?)?.toInt() ?? 0;
    return TypeCounts(total: n('total'), active: n('active'), pending: n('pending'), suspended: n('suspended'));
  }
}

/// An organisation waiting for PassPoint to activate it.
class AwaitingOrganization {
  final int id;
  final OrganizationType type;
  final String name;
  final String adminName;
  final String adminEmail;
  final DateTime createdAt;

  const AwaitingOrganization({
    required this.id,
    required this.type,
    required this.name,
    required this.adminName,
    required this.adminEmail,
    required this.createdAt,
  });

  factory AwaitingOrganization.fromJson(Map<String, dynamic> json) {
    final admin = json['admin'] as Map<String, dynamic>? ?? const {};
    return AwaitingOrganization(
      id: json['id'] as int,
      type: _type(json['type']),
      name: json['name'] as String? ?? '',
      adminName: admin['fullName'] as String? ?? '',
      adminEmail: admin['email'] as String? ?? '',
      createdAt: _date(json['createdAt']) ?? DateTime.now(),
    );
  }
}

/// The platform-wide numbers on the super admin home.
class PlatformDashboard {
  final int usersTotal;
  final int usersActive;
  final int usersSuspended;
  final int organizationsTotal;
  final int organizationsPending;
  final Map<OrganizationType, TypeCounts> byType;
  final int pendingMemberships;
  final int gateEntriesToday;
  final int signInsToday;
  final List<AwaitingOrganization> awaitingActivation;

  const PlatformDashboard({
    required this.usersTotal,
    required this.usersActive,
    required this.usersSuspended,
    required this.organizationsTotal,
    required this.organizationsPending,
    required this.byType,
    required this.pendingMemberships,
    required this.gateEntriesToday,
    required this.signInsToday,
    required this.awaitingActivation,
  });

  factory PlatformDashboard.fromJson(Map<String, dynamic> json) {
    final users = json['users'] as Map<String, dynamic>? ?? const {};
    final organizations = json['organizations'] as Map<String, dynamic>? ?? const {};
    final today = json['today'] as Map<String, dynamic>? ?? const {};
    final awaiting = json['awaitingActivation'];
    int n(Map<String, dynamic> map, String key) => (map[key] as num?)?.toInt() ?? 0;
    return PlatformDashboard(
      usersTotal: n(users, 'total'),
      usersActive: n(users, 'active'),
      usersSuspended: n(users, 'suspended'),
      organizationsTotal: n(organizations, 'total'),
      organizationsPending: n(organizations, 'pending'),
      byType: {for (final type in OrganizationType.values) type: TypeCounts.fromJson(organizations[type.name])},
      pendingMemberships: n(json, 'pendingMemberships'),
      gateEntriesToday: n(today, 'gateEntries'),
      signInsToday: n(today, 'signIns'),
      awaitingActivation: awaiting is List
          ? awaiting.whereType<Map<String, dynamic>>().map(AwaitingOrganization.fromJson).toList()
          : const [],
    );
  }
}

/// The person who registered an organisation.
class OrganizationAdmin {
  final int id;
  final String fullName;
  final String email;
  final String? phone;

  /// Null when the backend did not say.
  final bool? emailVerified;

  const OrganizationAdmin({required this.id, required this.fullName, required this.email, this.phone, this.emailVerified});

  factory OrganizationAdmin.fromJson(Object? json) {
    final map = json is Map<String, dynamic> ? json : const <String, dynamic>{};
    return OrganizationAdmin(
      id: map['id'] as int? ?? 0,
      fullName: map['fullName'] as String? ?? '',
      email: map['email'] as String? ?? '',
      phone: map['phone'] as String?,
      emailVerified: map.containsKey('emailVerifiedAt') ? map['emailVerifiedAt'] != null : null,
    );
  }
}

/// Units available when Super Admin sets an organisation's plan expiration.
enum PlanDurationUnit {
  hours('hours', 'Hours'),
  days('days', 'Days'),
  weeks('weeks', 'Weeks'),
  months('months', 'Months'),
  years('years', 'Years');

  final String key;
  final String label;
  const PlanDurationUnit(this.key, this.label);

  /// Adds [amount] of this unit to [from], clamping day-of-month for months/years.
  DateTime addTo(DateTime from, int amount) {
    switch (this) {
      case PlanDurationUnit.hours:
        return from.add(Duration(hours: amount));
      case PlanDurationUnit.days:
        return from.add(Duration(days: amount));
      case PlanDurationUnit.weeks:
        return from.add(Duration(days: amount * 7));
      case PlanDurationUnit.months:
        return _addMonths(from, amount);
      case PlanDurationUnit.years:
        return _addMonths(from, amount * 12);
    }
  }

  static DateTime _addMonths(DateTime from, int months) {
    final totalMonths = (from.year * 12 + (from.month - 1)) + months;
    final targetYear = totalMonths ~/ 12;
    final targetMonth = (totalMonths % 12) + 1;
    final lastDayOfMonth = DateTime(targetYear, targetMonth + 1, 0).day;
    final clampedDay = from.day > lastDayOfMonth ? lastDayOfMonth : from.day;
    return DateTime(targetYear, targetMonth, clampedDay, from.hour, from.minute, from.second);
  }
}

/// An estate, school or event organiser, as the super admin sees it.
class PlatformOrganization {
  final int id;
  final OrganizationType type;
  final String name;
  final String status;
  final String? address;
  final String? city;
  final int? totalHouses;
  final String? schoolType;
  final String? description;
  final OrganizationAdmin admin;
  final int memberCount;
  final DateTime createdAt;
  final DateTime? expiresAt;

  const PlatformOrganization({
    required this.id,
    required this.type,
    required this.name,
    required this.status,
    required this.admin,
    required this.createdAt,
    this.address,
    this.city,
    this.totalHouses,
    this.schoolType,
    this.description,
    this.memberCount = 0,
    this.expiresAt,
  });

  factory PlatformOrganization.fromJson(Map<String, dynamic> json) => PlatformOrganization(
        id: json['id'] as int,
        type: _type(json['type']),
        name: json['name'] as String? ?? '',
        status: json['status'] as String? ?? 'pending',
        address: json['address'] as String?,
        city: json['city'] as String?,
        totalHouses: (json['totalHouses'] as num?)?.toInt(),
        schoolType: json['schoolType'] as String?,
        description: json['description'] as String?,
        admin: OrganizationAdmin.fromJson(json['admin']),
        memberCount: (json['memberCount'] as num?)?.toInt() ?? 0,
        createdAt: _date(json['createdAt']) ?? DateTime.now(),
        expiresAt: _date(json['expiresAt'] ?? json['planExpiresAt']),
      );

  /// "1 Admiralty Way, Lagos" or the school's location.
  String? get place {
    final parts = [address, city].whereType<String>().where((p) => p.isNotEmpty).toList();
    return parts.isEmpty ? null : parts.join(', ');
  }
}

/// One member of an organisation, in the organisation's details.
class OrganizationMember {
  final int id;
  final String roleLabel;
  final String status;
  final int userId;
  final String fullName;
  final String email;

  const OrganizationMember({
    required this.id,
    required this.roleLabel,
    required this.status,
    required this.userId,
    required this.fullName,
    required this.email,
  });

  factory OrganizationMember.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>? ?? const {};
    return OrganizationMember(
      id: json['id'] as int,
      roleLabel: json['roleLabel'] as String? ?? '',
      status: json['status'] as String? ?? '',
      userId: user['id'] as int? ?? 0,
      fullName: user['fullName'] as String? ?? '',
      email: user['email'] as String? ?? '',
    );
  }
}

/// Everything about one organisation.
class OrganizationDetails {
  final PlatformOrganization organization;
  final Map<String, int> counts;
  final List<OrganizationMember> members;

  const OrganizationDetails({required this.organization, required this.counts, required this.members});

  factory OrganizationDetails.fromJson(Map<String, dynamic> json) {
    final counts = json['counts'];
    final members = json['members'];
    return OrganizationDetails(
      organization: PlatformOrganization.fromJson(json['organization'] as Map<String, dynamic>),
      counts: counts is Map ? counts.map((k, v) => MapEntry(k.toString(), (v as num?)?.toInt() ?? 0)) : const {},
      members: members is List ? members.whereType<Map<String, dynamic>>().map(OrganizationMember.fromJson).toList() : const [],
    );
  }
}

/// One of a user's accounts, as the super admin sees it.
class UserAccount {
  final String roleLabel;
  final String status;
  final String organizationName;
  final String organizationStatus;
  final OrganizationType organizationType;

  const UserAccount({
    required this.roleLabel,
    required this.status,
    required this.organizationName,
    required this.organizationStatus,
    required this.organizationType,
  });

  factory UserAccount.fromJson(Map<String, dynamic> json) {
    final organization = json['organization'] as Map<String, dynamic>? ?? const {};
    return UserAccount(
      roleLabel: json['roleLabel'] as String? ?? roleFromKey(json['role'] as String?)?.title ?? '',
      status: json['status'] as String? ?? '',
      organizationName: organization['name'] as String? ?? '',
      organizationStatus: organization['status'] as String? ?? '',
      organizationType: _type(organization['type']),
    );
  }
}

/// A person on the platform. Never includes a password: nobody can read one.
class PlatformUser {
  final int id;
  final String fullName;
  final String email;
  final String? phone;
  final String status;
  final bool isSuperAdmin;
  final bool mustChangePassword;
  final bool emailVerified;
  final DateTime? lastLoginAt;
  final DateTime createdAt;
  final List<UserAccount> accounts;

  const PlatformUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.status,
    required this.createdAt,
    this.phone,
    this.isSuperAdmin = false,
    this.mustChangePassword = false,
    this.emailVerified = false,
    this.lastLoginAt,
    this.accounts = const [],
  });

  factory PlatformUser.fromJson(Map<String, dynamic> json) {
    final memberships = json['memberships'];
    return PlatformUser(
      id: json['id'] as int,
      fullName: json['fullName'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String?,
      status: json['status'] as String? ?? 'active',
      isSuperAdmin: json['isSuperAdmin'] as bool? ?? false,
      mustChangePassword: json['mustChangePassword'] as bool? ?? false,
      emailVerified: json['emailVerifiedAt'] != null,
      lastLoginAt: _date(json['lastLoginAt']),
      createdAt: _date(json['createdAt']) ?? DateTime.now(),
      accounts: memberships is List ? memberships.whereType<Map<String, dynamic>>().map(UserAccount.fromJson).toList() : const [],
    );
  }

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return parts.isEmpty ? '?' : parts[0][0].toUpperCase();
  }
}

/// One line of the audit log: a sign-in, a lockout, an approval, a change.
class AuditEntry {
  final int id;
  final DateTime time;
  final String action;
  final String? userName;
  final String? userEmail;
  final String? ip;
  final Map<String, dynamic> details;

  const AuditEntry({
    required this.id,
    required this.time,
    required this.action,
    this.userName,
    this.userEmail,
    this.ip,
    this.details = const {},
  });

  factory AuditEntry.fromJson(Map<String, dynamic> json) {
    final user = json['user'];
    final metadata = json['metadata'];
    return AuditEntry(
      id: json['id'] as int,
      time: _date(json['time']) ?? DateTime.now(),
      action: json['action'] as String? ?? '',
      userName: user is Map ? user['fullName'] as String? : null,
      userEmail: user is Map ? user['email'] as String? : null,
      ip: json['ip'] as String?,
      details: metadata is Map<String, dynamic> ? metadata : const {},
    );
  }

  /// "login.failed" → "Login failed".
  String get title => capitalize(action.replaceAll('.', ' ').replaceAll('_', ' '));

  bool get isWarning =>
      action.contains('failed') || action.contains('locked') || action.contains('reuse') || action.contains('wrong_password');
}

/// One gate event anywhere on the platform.
class PlatformGateEntry {
  final int id;
  final DateTime time;
  final String action;
  final String result;
  final String? reason;
  final String code;
  final String organizationName;
  final String officerName;
  final String? visitorName;
  final String? createdByName;

  const PlatformGateEntry({
    required this.id,
    required this.time,
    required this.action,
    required this.result,
    required this.code,
    required this.organizationName,
    required this.officerName,
    this.reason,
    this.visitorName,
    this.createdByName,
  });

  factory PlatformGateEntry.fromJson(Map<String, dynamic> json) {
    final organization = json['organization'];
    final officer = json['officer'];
    final createdBy = json['createdBy'];
    return PlatformGateEntry(
      id: json['id'] as int,
      time: _date(json['time']) ?? DateTime.now(),
      action: json['action'] as String? ?? 'entry',
      result: json['result'] as String? ?? 'denied',
      reason: json['reason'] as String?,
      code: json['code'] as String? ?? '',
      organizationName: organization is Map ? organization['name'] as String? ?? '' : '',
      officerName: officer is Map ? officer['fullName'] as String? ?? '' : '',
      visitorName: json['visitorName'] as String?,
      createdByName: createdBy is Map ? createdBy['fullName'] as String? : null,
    );
  }

  bool get isDenied => result == 'denied';
}

/// One platform rule and the range it may be set to.
class PlatformSetting {
  final String key;
  final String label;
  final String help;
  final int value;
  final int min;
  final int max;

  const PlatformSetting({
    required this.key,
    required this.label,
    required this.help,
    required this.value,
    required this.min,
    required this.max,
  });

  static const _text = {
    'passMaxWindowDays': ('Longest visitor code', 'The most days one visitor or pickup code may stay valid.'),
    'passMaxDaysAhead': ('Booking ahead', 'How many days ahead a code may be created for.'),
  };

  static List<PlatformSetting> fromJson(Map<String, dynamic> json) {
    final settings = json['settings'] as Map<String, dynamic>? ?? const {};
    final rules = json['rules'] as Map<String, dynamic>? ?? const {};
    return [
      for (final key in rules.keys)
        PlatformSetting(
          key: key,
          label: _text[key]?.$1 ?? key,
          help: _text[key]?.$2 ?? '',
          value: (settings[key] as num?)?.toInt() ?? ((rules[key] as Map)['default'] as num).toInt(),
          min: ((rules[key] as Map)['min'] as num).toInt(),
          max: ((rules[key] as Map)['max'] as num).toInt(),
        ),
    ];
  }
}
