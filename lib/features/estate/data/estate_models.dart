import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

export '../../../core/models/paged.dart';

// ---------------------------------------------------------------------------
// Formatting
// ---------------------------------------------------------------------------

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// "9:00 AM"
String formatPassTime(DateTime t) {
  final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final minute = t.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${t.hour < 12 ? 'AM' : 'PM'}';
}

/// "14 Oct 2026"
String formatPassDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

/// "14 Oct, 9:00 AM – 3:00 PM", or across days "14 Oct 9:00 AM – 15 Oct 9:00 AM".
String formatWindow(DateTime from, DateTime to) {
  final sameDay = from.year == to.year && from.month == to.month && from.day == to.day;
  final start = '${from.day} ${_months[from.month - 1]}, ${formatPassTime(from)}';
  if (sameDay) return '$start – ${formatPassTime(to)}';
  return '$start – ${to.day} ${_months[to.month - 1]}, ${formatPassTime(to)}';
}

/// "Today 9:05 AM", "Yesterday 6:40 PM" or "12 Oct, 9:05 AM".
String formatMoment(DateTime t, {DateTime? now}) {
  final today = now ?? DateTime.now();
  final date = DateTime(t.year, t.month, t.day);
  final todayDate = DateTime(today.year, today.month, today.day);
  if (date == todayDate) return 'Today ${formatPassTime(t)}';
  if (date == todayDate.subtract(const Duration(days: 1))) return 'Yesterday ${formatPassTime(t)}';
  return '${t.day} ${_months[t.month - 1]}, ${formatPassTime(t)}';
}

DateTime? _date(Object? value) => value is String ? DateTime.tryParse(value)?.toLocal() : null;

// ---------------------------------------------------------------------------
// Visitor codes
// ---------------------------------------------------------------------------

/// Why someone is visiting, as the backend names it.
enum PassPurpose {
  personal('personal', 'Personal'),
  delivery('delivery', 'Delivery'),
  maintenance('maintenance', 'Maintenance'),
  eventGuest('event_guest', 'Event Guest'),
  other('other', 'Other');

  final String key;
  final String label;
  const PassPurpose(this.key, this.label);

  static PassPurpose fromKey(String? key) => values.firstWhere((p) => p.key == key, orElse: () => other);
}

/// Where a visitor code stands, as shown to people.
enum PassStatus {
  active('active', 'Active'),
  expired('expired', 'Expired'),
  checkedIn('checked_in', 'Inside'),
  checkedOut('checked_out', 'Left'),
  revoked('revoked', 'Revoked');

  final String key;
  final String label;
  const PassStatus(this.key, this.label);

  static PassStatus fromKey(String? key) => values.firstWhere((s) => s.key == key, orElse: () => expired);

  Color get color => switch (this) {
        PassStatus.active => AppColors.primaryGold,
        PassStatus.checkedIn => AppColors.success,
        PassStatus.checkedOut => AppColors.textSecondary,
        PassStatus.expired => AppColors.textSecondary,
        PassStatus.revoked => AppColors.error,
      };
}

/// A house in the estate, with its street.
class HouseRef {
  final int id;
  final String number;
  final int? streetId;
  final String street;

  const HouseRef({required this.id, required this.number, required this.street, this.streetId});

  factory HouseRef.fromJson(Map<String, dynamic> json) {
    final street = json['street'];
    return HouseRef(
      id: json['id'] as int,
      number: json['number']?.toString() ?? '',
      streetId: street is Map ? street['id'] as int? : null,
      street: street is Map ? street['name']?.toString() ?? '' : street?.toString() ?? '',
    );
  }

  /// "House 24, Block B". Numbers that already say "House" are not repeated.
  String get label {
    final house = number.toLowerCase().startsWith('house') ? number : 'House $number';
    return street.isEmpty ? house : '$house, $street';
  }
}

/// A visitor code: who may come in, to which house, and when.
class VisitorPass {
  final int id;
  final String code;

  /// What the QR image holds: the code plus a signature the gate checks.
  final String qrData;
  final String visitorName;
  final String? phone;
  final PassPurpose purpose;
  final PassStatus status;
  final DateTime validFrom;
  final DateTime validTo;
  final HouseRef house;
  final String? hostName;
  final String createdByName;
  final String createdByRoleLabel;
  final String? admittedByName;
  final DateTime? checkedInAt;
  final DateTime? checkedOutAt;
  final DateTime createdAt;

  /// While the visitor is inside: the code they show at the gate to leave.
  /// Only the resident and the admin are sent it.
  final String? exitCode;
  final String? exitQrData;
  final DateTime? exitCodeValidTo;

  const VisitorPass({
    required this.id,
    required this.code,
    required this.qrData,
    required this.visitorName,
    required this.purpose,
    required this.status,
    required this.validFrom,
    required this.validTo,
    required this.house,
    required this.createdByName,
    required this.createdByRoleLabel,
    required this.createdAt,
    this.phone,
    this.hostName,
    this.admittedByName,
    this.checkedInAt,
    this.checkedOutAt,
    this.exitCode,
    this.exitQrData,
    this.exitCodeValidTo,
  });

  factory VisitorPass.fromJson(Map<String, dynamic> json) {
    final host = json['host'];
    final createdBy = json['createdBy'];
    final admittedBy = json['admittedBy'];
    return VisitorPass(
      id: json['id'] as int,
      code: json['code'] as String? ?? '',
      qrData: json['qrData'] as String? ?? json['code'] as String? ?? '',
      visitorName: json['visitorName'] as String? ?? '',
      phone: json['phone'] as String?,
      purpose: PassPurpose.fromKey(json['purpose'] as String?),
      status: PassStatus.fromKey(json['status'] as String?),
      validFrom: _date(json['validFrom']) ?? DateTime.now(),
      validTo: _date(json['validTo']) ?? DateTime.now(),
      house: HouseRef.fromJson(json['house'] as Map<String, dynamic>),
      hostName: host is Map ? host['fullName'] as String? : null,
      createdByName: createdBy is Map ? createdBy['fullName'] as String? ?? '' : '',
      createdByRoleLabel: createdBy is Map ? createdBy['roleLabel'] as String? ?? '' : '',
      admittedByName: admittedBy is Map ? admittedBy['fullName'] as String? : null,
      checkedInAt: _date(json['checkedInAt']),
      checkedOutAt: _date(json['checkedOutAt']),
      createdAt: _date(json['createdAt']) ?? DateTime.now(),
      exitCode: json['exitCode'] as String?,
      exitQrData: json['exitQrData'] as String?,
      exitCodeValidTo: _date(json['exitCodeValidTo']),
    );
  }

  bool get canRevoke => status == PassStatus.active;

  /// The visitor is inside, so an exit code can be made for them.
  bool get canGetExitCode => status == PassStatus.checkedIn;

  /// The exit code can still be used at the gate.
  bool exitCodeWorksAt(DateTime now) =>
      canGetExitCode && exitCode != null && exitCodeValidTo != null && now.isBefore(exitCodeValidTo!);

  /// What the visitor is sent so they can leave.
  String exitShareText({required String estateName}) => [
        'Hi $visitorName,',
        'Your exit code is: $exitCode',
        '',
        'Show it at the gate of $estateName when you leave.',
        if (exitCodeValidTo != null) 'Valid until: ${_shareMoment(exitCodeValidTo!)}',
        '',
        'Powered by Hentory',
      ].join('\n');

  /// The window has not started yet.
  bool notYetValidAt(DateTime now) => status == PassStatus.active && now.isBefore(validFrom);

  String get windowText => formatWindow(validFrom, validTo);

  /// What the visitor is sent when the code is shared: the code, where to
  /// go (house, estate, street address) and when it works.
  String shareText({required String estateName, String? estateAddress, String? city}) {
    final address = estateAddress?.trim() ?? '';
    final town = city?.trim() ?? '';
    final location = [
      house.label,
      estateName,
      address,
      // Most addresses already end with the city.
      if (!address.toLowerCase().contains(town.toLowerCase())) town,
    ].where((part) => part.isNotEmpty).join(', ');
    return [
      'Hi $visitorName,',
      'Your one-time code is: $code',
      '',
      'Location: $location',
      'From: ${_shareMoment(validFrom)}',
      'To: ${_shareMoment(validTo)}',
      '',
      'Powered by Hentory',
    ].join('\n');
  }
}

/// "16/10/2026, 09:00 PM"
String _shareMoment(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '${two(t.day)}/${two(t.month)}/${t.year}, ${two(hour)}:${two(t.minute)} ${t.hour < 12 ? 'AM' : 'PM'}';
}

/// What the gate learned about a scanned or typed code.
class GateLookup {
  /// True when the code shown was an exit code (the visitor is leaving).
  final bool isExit;

  /// Entry codes: valid, not_yet_valid, expired, already_used, revoked or invalid.
  /// Exit codes: valid, expired or already_left.
  final String verdict;
  final bool canAdmit;
  final bool canLetOut;
  final String message;
  final VisitorPass? pass;

  const GateLookup({
    required this.verdict,
    required this.canAdmit,
    required this.message,
    this.isExit = false,
    this.canLetOut = false,
    this.pass,
  });

  factory GateLookup.fromJson(Map<String, dynamic> json) {
    final pass = json['pass'];
    return GateLookup(
      isExit: json['kind'] == 'exit',
      verdict: json['verdict'] as String? ?? 'invalid',
      canAdmit: json['canAdmit'] as bool? ?? false,
      canLetOut: json['canLetOut'] as bool? ?? false,
      message: json['message'] as String? ?? '',
      pass: pass is Map<String, dynamic> ? VisitorPass.fromJson(pass) : null,
    );
  }
}

/// One line of the gate log: an entry, exit or refusal.
class GateLogEntry {
  final int id;
  final DateTime time;

  /// entry or exit.
  final String action;

  /// success or denied.
  final String result;
  final String? reason;
  final String code;
  final String? visitorName;
  final String? houseLabel;
  final String? hostName;
  final String? createdByName;
  final String? createdByRoleLabel;
  final String officerName;

  const GateLogEntry({
    required this.id,
    required this.time,
    required this.action,
    required this.result,
    required this.code,
    required this.officerName,
    this.reason,
    this.visitorName,
    this.houseLabel,
    this.hostName,
    this.createdByName,
    this.createdByRoleLabel,
  });

  factory GateLogEntry.fromJson(Map<String, dynamic> json) {
    final house = json['house'];
    final createdBy = json['createdBy'];
    final officer = json['officer'];
    return GateLogEntry(
      id: json['id'] as int,
      time: _date(json['time']) ?? DateTime.now(),
      action: json['action'] as String? ?? 'entry',
      result: json['result'] as String? ?? 'denied',
      reason: json['reason'] as String?,
      code: json['code'] as String? ?? '',
      visitorName: json['visitorName'] as String?,
      houseLabel: house is Map<String, dynamic> ? HouseRef.fromJson(house).label : null,
      hostName: json['host'] as String?,
      createdByName: createdBy is Map ? createdBy['fullName'] as String? : null,
      createdByRoleLabel: createdBy is Map ? createdBy['roleLabel'] as String? : null,
      officerName: officer is Map ? officer['fullName'] as String? ?? '' : '',
    );
  }

  bool get isDenied => result == 'denied';
  bool get isExit => action == 'exit';

  /// "Expired", "Already used"... from the backend's reason code.
  String? get reasonText {
    final value = reason;
    if (value == null || value.isEmpty) return null;
    const known = {
      'expired': 'Expired',
      'not_yet_valid': 'Not valid yet',
      'already_used': 'Already used',
      'revoked': 'Revoked',
      'invalid': 'Code not found',
      'forged_qr': 'Fake QR code',
      'wrong_organisation': 'QR from another estate',
      'wrong_code_type': 'Not a visitor code',
      'already_left': 'Visitor already left',
      'exit code': 'Left with an exit code',
    };
    return known[value] ?? value[0].toUpperCase() + value.substring(1).replaceAll('_', ' ');
  }
}

// ---------------------------------------------------------------------------
// Dashboard numbers
// ---------------------------------------------------------------------------

/// The counters on an estate home screen. Which ones are filled depends on
/// the role: a resident gets their own codes, security gets today's gate,
/// the admin gets everything.
class EstateDashboard {
  final Map<String, dynamic> _raw;
  final List<VisitorPass> recentPasses;

  EstateDashboard(this._raw)
      : recentPasses = (_raw['recentPasses'] is List)
            ? (_raw['recentPasses'] as List).whereType<Map<String, dynamic>>().map(VisitorPass.fromJson).toList()
            : const [];

  int count(String key) => (_raw[key] as num?)?.toInt() ?? 0;

  int get activePasses => count('activePasses');
  int get insideNow => count('insideNow');
  int get totalPasses => count('totalPasses');
  int get expected => count('expected');
  int get admittedToday => count('admittedToday');
  int get deniedToday => count('deniedToday');
  int get users => count('users');
  int get residents => count('residents');
  int get security => count('security');
  int get streets => count('streets');
  int get houses => count('houses');
  int get occupiedHouses => count('occupiedHouses');
  int get entriesToday => count('entriesToday');
  int get entriesTotal => count('entriesTotal');
  int get pendingApprovals => count('pendingApprovals');
  int get pendingChangeRequests => count('pendingChangeRequests');
}

// ---------------------------------------------------------------------------
// Estate admin
// ---------------------------------------------------------------------------

class EstateHouse {
  final int id;
  final String number;
  final int residentCount;

  const EstateHouse({required this.id, required this.number, required this.residentCount});
}

class EstateStreet {
  final int id;
  final String name;
  final List<EstateHouse> houses;

  const EstateStreet({required this.id, required this.name, required this.houses});

  factory EstateStreet.fromJson(Map<String, dynamic> json) {
    final houses = json['houses'];
    return EstateStreet(
      id: json['id'] as int,
      name: json['name'] as String? ?? '',
      houses: houses is List
          ? houses
              .whereType<Map<String, dynamic>>()
              .map((h) => EstateHouse(
                    id: h['id'] as int,
                    number: h['number']?.toString() ?? '',
                    residentCount: (h['residentCount'] as num?)?.toInt() ?? 0,
                  ))
              .toList()
          : const [],
    );
  }

  int get occupied => houses.where((h) => h.residentCount > 0).length;
}

/// A resident or security officer of the estate.
class EstateMember {
  final int id;

  /// resident or estate_security.
  final String role;

  /// pending, active, rejected or suspended.
  final String status;
  final int userId;
  final String fullName;
  final String email;
  final String? phone;
  final HouseRef? house;
  final String? assignedGate;
  final String? shift;
  final DateTime? lastLoginAt;
  final DateTime createdAt;

  const EstateMember({
    required this.id,
    required this.role,
    required this.status,
    required this.userId,
    required this.fullName,
    required this.email,
    required this.createdAt,
    this.phone,
    this.house,
    this.assignedGate,
    this.shift,
    this.lastLoginAt,
  });

  factory EstateMember.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>? ?? const {};
    final house = json['house'];
    return EstateMember(
      id: json['id'] as int,
      role: json['role'] as String? ?? 'resident',
      status: json['status'] as String? ?? 'pending',
      userId: user['id'] as int? ?? 0,
      fullName: user['fullName'] as String? ?? '',
      email: user['email'] as String? ?? '',
      phone: user['phone'] as String?,
      house: house is Map<String, dynamic> ? HouseRef.fromJson(house) : null,
      assignedGate: json['assignedGate'] as String?,
      shift: json['shift'] as String?,
      lastLoginAt: _date(user['lastLoginAt']),
      createdAt: _date(json['createdAt']) ?? DateTime.now(),
    );
  }

  bool get isSecurity => role == 'estate_security';
  String get roleLabel => isSecurity ? 'Estate Security' : 'Resident';

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return parts.isEmpty ? '?' : parts[0][0].toUpperCase();
  }
}

/// A resident's or officer's request to move house, waiting for the admin.
class ChangeRequest {
  final int membershipId;
  final String fullName;
  final String email;
  final String? from;
  final String? to;
  final DateTime? requestedAt;

  const ChangeRequest({
    required this.membershipId,
    required this.fullName,
    required this.email,
    this.from,
    this.to,
    this.requestedAt,
  });

  factory ChangeRequest.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>? ?? const {};
    String? place(Object? side) {
      if (side is! Map) return null;
      final house = side['house'];
      final schoolClass = side['class'];
      if (house is Map<String, dynamic>) return HouseRef.fromJson(house).label;
      if (schoolClass is Map) return schoolClass['name'] as String?;
      return null;
    }

    return ChangeRequest(
      membershipId: json['membershipId'] as int,
      fullName: user['fullName'] as String? ?? '',
      email: user['email'] as String? ?? '',
      from: place(json['current']),
      to: place(json['requested']),
      requestedAt: _date(json['requestedAt']),
    );
  }
}

/// A message from the estate admin to everyone in the estate.
class EstateNotice {
  final int id;
  final String title;
  final String message;
  final String postedBy;
  final DateTime createdAt;

  const EstateNotice({
    required this.id,
    required this.title,
    required this.message,
    required this.postedBy,
    required this.createdAt,
  });

  factory EstateNotice.fromJson(Map<String, dynamic> json) => EstateNotice(
        id: json['id'] as int,
        title: json['title'] as String? ?? '',
        message: json['message'] as String? ?? '',
        postedBy: json['postedBy'] as String? ?? '',
        createdAt: _date(json['createdAt']) ?? DateTime.now(),
      );
}
