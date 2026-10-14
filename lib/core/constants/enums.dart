import 'package:flutter/material.dart';

enum OrganizationType {
  estate,
  school,
  event,
}

extension OrganizationTypeExtension on OrganizationType {
  String get title {
    switch (this) {
      case OrganizationType.estate:
        return 'Estate';
      case OrganizationType.school:
        return 'School';
      case OrganizationType.event:
        return 'Event';
    }
  }

  IconData get icon {
    switch (this) {
      case OrganizationType.estate:
        return Icons.location_city_rounded;
      case OrganizationType.school:
        return Icons.school_rounded;
      case OrganizationType.event:
        return Icons.event_available_rounded;
    }
  }

  String get description {
    switch (this) {
      case OrganizationType.estate:
        return 'Residential gated estates and communities';
      case OrganizationType.school:
        return 'Academic schools and educational campuses';
      case OrganizationType.event:
        return 'Conferences, venues and private events';
    }
  }

  List<UserRole> get availableRoles {
    switch (this) {
      case OrganizationType.estate:
        return [
          UserRole.estateAdmin,
          UserRole.resident,
          UserRole.estateSecurity,
        ];
      case OrganizationType.school:
        return [
          UserRole.schoolAdmin,
          UserRole.teacher,
          UserRole.parent,
          UserRole.schoolSecurity,
        ];
      case OrganizationType.event:
        return [
          UserRole.eventOrganizer,
          UserRole.eventSecurity,
        ];
    }
  }
}

OrganizationType getOrganizationTypeForRole(UserRole role) {
  switch (role) {
    case UserRole.estateAdmin:
    case UserRole.resident:
    case UserRole.estateSecurity:
      return OrganizationType.estate;
    case UserRole.schoolAdmin:
    case UserRole.parent:
    case UserRole.teacher:
    case UserRole.schoolSecurity:
      return OrganizationType.school;
    case UserRole.eventOrganizer:
    case UserRole.eventSecurity:
      return OrganizationType.event;
    case UserRole.superAdmin:
      return OrganizationType.estate;
  }
}

enum UserRole {
  superAdmin,
  estateAdmin,
  resident,
  schoolAdmin,
  parent,
  teacher,
  estateSecurity,
  schoolSecurity,
  eventOrganizer,
  eventSecurity,
}

extension UserRoleExtension on UserRole {
  String get title {
    switch (this) {
      case UserRole.superAdmin:
        return 'Super Admin';
      case UserRole.estateAdmin:
        return 'Estate Admin';
      case UserRole.resident:
        return 'Estate Resident';
      case UserRole.schoolAdmin:
        return 'School Admin';
      case UserRole.parent:
        return 'Parent';
      case UserRole.teacher:
        return 'Teacher';
      case UserRole.estateSecurity:
        return 'Estate Security';
      case UserRole.schoolSecurity:
        return 'School Security';
      case UserRole.eventOrganizer:
        return 'Event Organizer';
      case UserRole.eventSecurity:
        return 'Event Security';
    }
  }

  IconData get icon {
    switch (this) {
      case UserRole.superAdmin:
        return Icons.admin_panel_settings_rounded;
      case UserRole.estateAdmin:
        return Icons.location_city_rounded;
      case UserRole.resident:
        return Icons.home_rounded;
      case UserRole.schoolAdmin:
        return Icons.school_rounded;
      case UserRole.parent:
        return Icons.people_alt_rounded;
      case UserRole.teacher:
        return Icons.co_present_rounded;
      case UserRole.estateSecurity:
        return Icons.shield_rounded;
      case UserRole.schoolSecurity:
        return Icons.verified_user_rounded;
      case UserRole.eventOrganizer:
        return Icons.event_available_rounded;
      case UserRole.eventSecurity:
        return Icons.badge_rounded;
    }
  }

  String get description {
    switch (this) {
      case UserRole.superAdmin:
        return 'Controls and monitors the entire platform.';
      case UserRole.estateAdmin:
        return 'Manages a residential estate, approvals, and properties.';
      case UserRole.resident:
        return 'Manages visitor entry and creates access passes.';
      case UserRole.schoolAdmin:
        return 'Manages academic workflows, teachers, and security.';
      case UserRole.parent:
        return 'Tracks children and authorizes secure pickup passes.';
      case UserRole.teacher:
        return 'Manages class student lists and tracks attendance.';
      case UserRole.estateSecurity:
        return 'Verifies visitors and controls estate entry/exit.';
      case UserRole.schoolSecurity:
        return 'Checks students in and validates pickup passes.';
      case UserRole.eventOrganizer:
        return 'Registers events and manages unique guest invitations.';
      case UserRole.eventSecurity:
        return 'Verifies event guest lists and checks invitations.';
    }
  }

  // Returns true if this role is a Security officer of any kind
  bool get isSecurity =>
      this == UserRole.estateSecurity ||
      this == UserRole.schoolSecurity ||
      this == UserRole.eventSecurity;
}

enum AccountStatus {
  pending,
  approved,
  active,
  rejected,
  suspended,
  blocked,
}

extension AccountStatusExtension on AccountStatus {
  String get label {
    switch (this) {
      case AccountStatus.pending:
        return 'Pending Approval';
      case AccountStatus.approved:
        return 'Approved';
      case AccountStatus.active:
        return 'Active';
      case AccountStatus.rejected:
        return 'Rejected';
      case AccountStatus.suspended:
        return 'Suspended';
      case AccountStatus.blocked:
        return 'Blocked';
    }
  }
}

enum VerificationType {
  visitorPass,
  studentPass,
  pickupPass,
  eventInvitation,
}

extension VerificationTypeExtension on VerificationType {
  String get label {
    switch (this) {
      case VerificationType.visitorPass:
        return 'Visitor Pass';
      case VerificationType.studentPass:
        return 'Student QR';
      case VerificationType.pickupPass:
        return 'Pickup Pass';
      case VerificationType.eventInvitation:
        return 'Event Invitation';
    }
  }
}

enum VerificationResult {
  success,
  alreadyUsed,
  expired,
  invalid,
  unauthorized,
}

extension VerificationResultExtension on VerificationResult {
  String get title {
    switch (this) {
      case VerificationResult.success:
        return 'Valid Pass';
      case VerificationResult.alreadyUsed:
        return 'Already Used';
      case VerificationResult.expired:
        return 'Expired Pass';
      case VerificationResult.invalid:
        return 'Invalid Pass';
      case VerificationResult.unauthorized:
        return 'Access Denied';
    }
  }

  String get description {
    switch (this) {
      case VerificationResult.success:
        return 'The check-in has been successfully verified.';
      case VerificationResult.alreadyUsed:
        return 'This pass has already been scanned and processed.';
      case VerificationResult.expired:
        return 'The validity period for this pass has expired.';
      case VerificationResult.invalid:
        return 'This pass is not recognized or is registered to another organization.';
      case VerificationResult.unauthorized:
        return 'The user is not authorized for entry/exit at this location.';
    }
  }
}
