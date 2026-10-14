import '../constants/enums.dart';

/// Reads the backend's role key (for example `estate_admin`) as a [UserRole].
UserRole? roleFromKey(String? key) {
  switch (key) {
    case 'estate_admin':
      return UserRole.estateAdmin;
    case 'resident':
      return UserRole.resident;
    case 'estate_security':
      return UserRole.estateSecurity;
    case 'school_admin':
      return UserRole.schoolAdmin;
    case 'teacher':
      return UserRole.teacher;
    case 'parent':
      return UserRole.parent;
    case 'school_security':
      return UserRole.schoolSecurity;
    case 'event_organizer':
      return UserRole.eventOrganizer;
    case 'event_security':
      return UserRole.eventSecurity;
  }
  return null;
}

extension UserRoleKey on UserRole {
  /// The backend's name for this role.
  String get apiKey {
    switch (this) {
      case UserRole.superAdmin:
        return 'super_admin';
      case UserRole.estateAdmin:
        return 'estate_admin';
      case UserRole.resident:
        return 'resident';
      case UserRole.estateSecurity:
        return 'estate_security';
      case UserRole.schoolAdmin:
        return 'school_admin';
      case UserRole.teacher:
        return 'teacher';
      case UserRole.parent:
        return 'parent';
      case UserRole.schoolSecurity:
        return 'school_security';
      case UserRole.eventOrganizer:
        return 'event_organizer';
      case UserRole.eventSecurity:
        return 'event_security';
    }
  }
}

/// The signed-in person.
class AppUser {
  final int id;
  final String fullName;
  final String email;
  final String? phone;
  final bool isSuperAdmin;
  final bool mustChangePassword;
  final bool emailVerified;
  final String? photoUrl;

  const AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    this.phone,
    this.isSuperAdmin = false,
    this.mustChangePassword = false,
    this.emailVerified = true,
    this.photoUrl,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'] as int,
        fullName: json['fullName'] as String? ?? '',
        email: json['email'] as String? ?? '',
        phone: json['phone'] as String?,
        isSuperAdmin: json['isSuperAdmin'] as bool? ?? false,
        mustChangePassword: json['mustChangePassword'] as bool? ?? false,
        emailVerified: json['emailVerified'] as bool? ?? true,
        photoUrl: json['photoUrl'] as String?,
      );

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    if (parts.isNotEmpty) return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
    return 'PP';
  }
}

/// An estate, school or event organiser, as its own members see it.
class OrganizationSummary {
  final int id;
  final OrganizationType type;
  final String name;
  final String status;

  /// Estates: the physical address. Schools: the location.
  final String? address;

  /// Estates only.
  final String? city;
  final int? totalHouses;

  /// Schools only: nursery, primary, secondary or other.
  final String? schoolType;

  /// Event organisers only.
  final String? description;

  const OrganizationSummary({
    required this.id,
    required this.type,
    required this.name,
    required this.status,
    this.address,
    this.city,
    this.totalHouses,
    this.schoolType,
    this.description,
  });

  factory OrganizationSummary.fromJson(Map<String, dynamic> json) => OrganizationSummary(
        id: json['id'] as int,
        type: OrganizationType.values.firstWhere(
          (type) => type.name == json['type'],
          orElse: () => OrganizationType.estate,
        ),
        name: json['name'] as String? ?? '',
        status: json['status'] as String? ?? 'pending',
        address: json['address'] as String?,
        city: json['city'] as String?,
        totalHouses: json['totalHouses'] as int?,
        schoolType: json['schoolType'] as String?,
        description: json['description'] as String?,
      );

  bool get isActive => status == 'active';
}

/// One of the user's accounts: this role in this organisation.
class Membership {
  final int id;
  final UserRole role;
  final String roleLabel;

  /// `pending`, `active`, `suspended` or `rejected`.
  final String status;

  /// True when this account's dashboard can be opened right now.
  final bool canEnter;
  final OrganizationSummary organization;

  /// Residents: "House 24, Palm Street". Teachers: the class. Event security: the event.
  final String? detail;

  /// Residents: their street and house. Teachers: their class.
  final int? streetId;
  final int? houseId;
  final int? classId;

  /// A move to another house or class the member asked for, still waiting
  /// for the admin, in words (for example "House 11, Block B"), or null.
  final String? pendingChange;

  const Membership({
    required this.id,
    required this.role,
    required this.roleLabel,
    required this.status,
    required this.canEnter,
    required this.organization,
    this.detail,
    this.streetId,
    this.houseId,
    this.classId,
    this.pendingChange,
  });

  static Membership? fromJson(Map<String, dynamic> json) {
    final role = roleFromKey(json['role'] as String?);
    if (role == null) return null;
    final house = json['house'];
    final schoolClass = json['class'];
    final event = json['event'];
    String? detail;
    if (house is Map<String, dynamic>) {
      detail = _houseLabel(house);
    } else if (schoolClass is Map<String, dynamic>) {
      detail = schoolClass['name'] as String?;
    } else if (event is Map<String, dynamic>) {
      detail = event['title'] as String?;
    }
    return Membership(
      id: json['id'] as int,
      role: role,
      roleLabel: json['roleLabel'] as String? ?? role.title,
      status: json['status'] as String? ?? 'pending',
      canEnter: json['canEnter'] as bool? ?? false,
      organization: OrganizationSummary.fromJson(json['organization'] as Map<String, dynamic>),
      detail: detail,
      streetId: house is Map<String, dynamic> && house['street'] is Map ? (house['street'] as Map)['id'] as int? : null,
      houseId: house is Map<String, dynamic> ? house['id'] as int? : null,
      classId: schoolClass is Map<String, dynamic> ? schoolClass['id'] as int? : null,
      pendingChange: _pendingChange(json['pendingChange']),
    );
  }

  /// "House 24, Palm Street". Numbers that already say "House" are not repeated.
  static String _houseLabel(Map<String, dynamic> house) {
    final number = house['number'].toString();
    final street = house['street'];
    final label = number.toLowerCase().startsWith('house') ? number : 'House $number';
    return street is Map ? '$label, ${street['name']}' : label;
  }

  static String? _pendingChange(Object? change) {
    if (change is! Map<String, dynamic>) return null;
    final toHouse = change['house'];
    final toClass = change['class'];
    if (toHouse is Map<String, dynamic>) return _houseLabel(toHouse);
    if (toClass is Map<String, dynamic>) return toClass['name'] as String?;
    return null;
  }

  /// Why this account cannot be opened yet, in plain words, or null if it can.
  String? get blockedReason {
    if (canEnter) return null;
    if (status == 'rejected') return 'Your registration was not approved.';
    if (status == 'suspended') return 'This account has been suspended.';
    if (status == 'pending') {
      return role.createsOrganization
          ? 'Waiting for PassPoint to activate ${organization.name}.'
          : 'Waiting for the ${organization.type.title.toLowerCase()} admin to approve you.';
    }
    if (!organization.isActive) {
      return organization.status == 'pending'
          ? 'Waiting for PassPoint to activate ${organization.name}.'
          : '${organization.name} is ${organization.status}.';
    }
    return 'This account cannot be opened right now.';
  }
}

extension on UserRole {
  bool get createsOrganization =>
      this == UserRole.estateAdmin || this == UserRole.schoolAdmin || this == UserRole.eventOrganizer;
}

/// A simple item from one of the public sign-up lists (an estate, a street,
/// a house, a school, a class or an event).
class PickItem {
  final int id;
  final String label;
  final String? subtitle;

  const PickItem({required this.id, required this.label, this.subtitle});
}
