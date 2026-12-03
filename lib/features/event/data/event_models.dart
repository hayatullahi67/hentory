import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

export '../../../core/models/paged.dart';
export '../../estate/data/estate_models.dart' show formatMoment, formatPassDate, formatPassTime;

DateTime? _date(Object? value) => value is String ? DateTime.tryParse(value)?.toLocal() : null;

String _capitalize(String value) => value.isEmpty ? value : value[0].toUpperCase() + value.substring(1);

/// The kinds of event, as the backend names them.
const eventTypes = {
  'wedding': 'Wedding',
  'conference': 'Conference',
  'concert': 'Concert',
  'private_party': 'Private Party',
  'corporate_gala': 'Corporate Gala',
  'other': 'Other',
};

/// Guest categories, as the backend names them.
const guestCategories = {'regular': 'Regular', 'vip': 'VIP', 'vvip': 'VVIP', 'vendor': 'Vendor', 'staff': 'Staff'};

Color categoryColor(String category) => switch (category) {
      'vvip' => const Color(0xFFD4AF37),
      'vip' => AppColors.brandRed,
      'vendor' => AppColors.pending,
      'staff' => const Color(0xFF2563EB),
      _ => AppColors.textSecondary,
    };

IconData eventTypeIcon(String type) => switch (type) {
      'wedding' => Icons.favorite_rounded,
      'conference' => Icons.mic_external_on_rounded,
      'concert' => Icons.music_note_rounded,
      'private_party' => Icons.celebration_rounded,
      'corporate_gala' => Icons.business_center_rounded,
      _ => Icons.event_rounded,
    };

/// Head counts for one event. An invitation counts as the guest plus the
/// extra people they may bring.
class EventStats {
  final int capacity;
  final int invitations;
  final int invitedPeople;
  final int checkedInInvitations;
  final int checkedInPeople;
  final int expectedInvitations;
  final int expectedPeople;
  final int spacesLeft;
  final int cancelledInvitations;

  const EventStats({
    this.capacity = 0,
    this.invitations = 0,
    this.invitedPeople = 0,
    this.checkedInInvitations = 0,
    this.checkedInPeople = 0,
    this.expectedInvitations = 0,
    this.expectedPeople = 0,
    this.spacesLeft = 0,
    this.cancelledInvitations = 0,
  });

  factory EventStats.fromJson(Object? json) {
    final map = json is Map ? json : const {};
    int n(String key) => (map[key] as num?)?.toInt() ?? 0;
    return EventStats(
      capacity: n('capacity'),
      invitations: n('invitations'),
      invitedPeople: n('invitedPeople'),
      checkedInInvitations: n('checkedInInvitations'),
      checkedInPeople: n('checkedInPeople'),
      expectedInvitations: n('expectedInvitations'),
      expectedPeople: n('expectedPeople'),
      spacesLeft: n('spacesLeft'),
      cancelledInvitations: n('cancelledInvitations'),
    );
  }

  /// Share of invited people already inside, 0 to 1.
  double get arrivalRate => invitedPeople == 0 ? 0 : checkedInPeople / invitedPeople;
}

/// One event run by an organiser.
class PlannedEvent {
  final int id;
  final String title;
  final String type;
  final DateTime startsAt;
  final String venue;
  final int capacity;

  /// active, cancelled or completed.
  final String status;
  final EventStats stats;

  /// Organiser dashboard only: how many security officers work it.
  final int? securityAssigned;

  const PlannedEvent({
    required this.id,
    required this.title,
    required this.type,
    required this.startsAt,
    required this.venue,
    required this.capacity,
    required this.status,
    this.stats = const EventStats(),
    this.securityAssigned,
  });

  factory PlannedEvent.fromJson(Map<String, dynamic> json) => PlannedEvent(
        id: json['id'] as int,
        title: json['title'] as String? ?? '',
        type: json['type'] as String? ?? 'other',
        startsAt: _date(json['startsAt']) ?? DateTime.now(),
        venue: json['venue'] as String? ?? '',
        capacity: (json['capacity'] as num?)?.toInt() ?? 0,
        status: json['status'] as String? ?? 'active',
        stats: EventStats.fromJson(json['stats']),
        securityAssigned: (json['securityAssigned'] as num?)?.toInt(),
      );

  String get typeLabel => eventTypes[type] ?? _capitalize(type);
  bool get isActive => status == 'active';

  Color get statusColor => switch (status) {
        'active' => AppColors.success,
        'completed' => AppColors.textSecondary,
        _ => AppColors.error,
      };
}

/// One guest's invitation. Checked in once at the door.
class Invitation {
  final int id;
  final String code;
  final String qrData;
  final String guestName;
  final String? phone;
  final String? email;
  final int guestsAllowed;
  final String? tableAssignment;
  final String category;
  final String? notes;

  /// invited, checked_in or cancelled.
  final String status;
  final DateTime? checkedInAt;
  final String? checkedInByName;
  final int? eventId;
  final String? eventTitle;
  final DateTime? eventStartsAt;
  final String? eventVenue;

  const Invitation({
    required this.id,
    required this.code,
    required this.qrData,
    required this.guestName,
    required this.guestsAllowed,
    required this.category,
    required this.status,
    this.phone,
    this.email,
    this.tableAssignment,
    this.notes,
    this.checkedInAt,
    this.checkedInByName,
    this.eventId,
    this.eventTitle,
    this.eventStartsAt,
    this.eventVenue,
  });

  factory Invitation.fromJson(Map<String, dynamic> json) {
    final checkedInBy = json['checkedInBy'];
    final event = json['event'];
    return Invitation(
      id: json['id'] as int,
      code: json['code'] as String? ?? '',
      qrData: json['qrData'] as String? ?? json['code'] as String? ?? '',
      guestName: json['guestName'] as String? ?? '',
      phone: json['phone'] as String?,
      email: json['email'] as String?,
      guestsAllowed: (json['guestsAllowed'] as num?)?.toInt() ?? 0,
      tableAssignment: json['tableAssignment'] as String?,
      category: json['category'] as String? ?? 'regular',
      notes: json['notes'] as String?,
      status: json['status'] as String? ?? 'invited',
      checkedInAt: _date(json['checkedInAt']),
      checkedInByName: checkedInBy is Map ? checkedInBy['fullName'] as String? : null,
      eventId: event is Map ? event['id'] as int? : null,
      eventTitle: event is Map ? event['title'] as String? : null,
      eventStartsAt: event is Map ? _date(event['startsAt']) : null,
      eventVenue: event is Map ? event['venue'] as String? : null,
    );
  }

  String get categoryLabel => guestCategories[category] ?? _capitalize(category);

  /// "Guest + 2"
  String get partyLabel => guestsAllowed == 0 ? 'Admits 1' : 'Admits ${guestsAllowed + 1} (guest + $guestsAllowed)';

  String get statusLabel => switch (status) {
        'checked_in' => 'Arrived',
        'cancelled' => 'Cancelled',
        _ => 'Invited',
      };

  Color get statusColor => switch (status) {
        'checked_in' => AppColors.success,
        'cancelled' => AppColors.error,
        _ => AppColors.primaryGold,
      };

  /// What the guest is sent when the invitation is shared.
  String shareText() => [
        'Hello $guestName,',
        '',
        'Your one-time Hentory code :$code',
        '',
        if (eventTitle != null) 'Event: $eventTitle',
        if (eventStartsAt != null) 'When: ${_when(eventStartsAt!)}',
        if (eventVenue != null) 'Address: $eventVenue',
        partyLabel,
        if (tableAssignment != null) 'Table: $tableAssignment',
        '',
        'To use Hentory in your community or school, please contact: hentoryapp@gmail.com',
        '',
        '',
        'Service delivered by Hentory',
      ].join('\n');

  static String _when(DateTime t) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '${t.day} ${months[t.month - 1]} ${t.year}, $hour:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
  }
}

/// What the door learned about a scanned or typed invitation code.
class DoorLookup {
  /// valid, already_checked_in, cancelled, event_not_active, wrong_event or invalid.
  final String verdict;
  final bool canCheckIn;
  final String message;
  final PlannedEvent? event;
  final Invitation? invitation;

  const DoorLookup({required this.verdict, required this.canCheckIn, required this.message, this.event, this.invitation});

  factory DoorLookup.fromJson(Map<String, dynamic> json) {
    final event = json['event'];
    final invitation = json['invitation'];
    return DoorLookup(
      verdict: json['verdict'] as String? ?? 'invalid',
      canCheckIn: json['canCheckIn'] as bool? ?? false,
      message: json['message'] as String? ?? '',
      event: event is Map<String, dynamic> ? PlannedEvent.fromJson(event) : null,
      invitation: invitation is Map<String, dynamic> ? Invitation.fromJson(invitation) : null,
    );
  }
}

/// One event at the door: a check-in, a refusal or an undone check-in.
class DoorLogEntry {
  final int id;
  final DateTime time;

  /// check_in or undo.
  final String action;

  /// success or denied.
  final String result;
  final String? reason;
  final String code;
  final String? guestName;
  final int guestsAllowed;
  final String? category;
  final String? tableAssignment;
  final String officerName;

  const DoorLogEntry({
    required this.id,
    required this.time,
    required this.action,
    required this.result,
    required this.code,
    required this.officerName,
    this.reason,
    this.guestName,
    this.guestsAllowed = 0,
    this.category,
    this.tableAssignment,
  });

  factory DoorLogEntry.fromJson(Map<String, dynamic> json) {
    final guest = json['guest'];
    final officer = json['officer'];
    return DoorLogEntry(
      id: json['id'] as int,
      time: _date(json['time']) ?? DateTime.now(),
      action: json['action'] as String? ?? 'check_in',
      result: json['result'] as String? ?? 'denied',
      reason: json['reason'] as String?,
      code: json['code'] as String? ?? '',
      guestName: guest is Map ? guest['guestName'] as String? : null,
      guestsAllowed: guest is Map ? (guest['guestsAllowed'] as num?)?.toInt() ?? 0 : 0,
      category: guest is Map ? guest['category'] as String? : null,
      tableAssignment: guest is Map ? guest['tableAssignment'] as String? : null,
      officerName: officer is Map ? officer['fullName'] as String? ?? '' : '',
    );
  }

  bool get isDenied => result == 'denied';
  bool get isUndo => action == 'undo';

  String? get reasonText {
    final value = reason;
    if (value == null || value.isEmpty) return null;
    const known = {
      'already_checked_in': 'Already checked in',
      'cancelled': 'Invitation cancelled',
      'event_not_active': 'Event not active',
      'wrong_event': 'Invitation for another event',
      'invalid': 'Code not found',
      'forged_qr': 'Fake QR code',
      'wrong_organisation': 'QR from another organiser',
      'wrong_code_type': 'Not an invitation',
    };
    return known[value] ?? _capitalize(value.replaceAll('_', ' '));
  }
}

/// The organiser's or the door officer's home numbers.
class EventDashboard {
  final Map<String, dynamic> _raw;

  const EventDashboard(this._raw);

  int _n(Object? map, String key) => map is Map ? (map[key] as num?)?.toInt() ?? 0 : 0;

  int get totalEvents => _n(_raw['events'], 'total');
  int get activeEvents => _n(_raw['events'], 'active');
  int get upcomingEvents => _n(_raw['events'], 'upcoming');
  int get securityTeam => (_raw['securityTeam'] as num?)?.toInt() ?? 0;
  int get pendingApprovals => (_raw['pendingApprovals'] as num?)?.toInt() ?? 0;

  /// Security only.
  String? get assignedGate => _raw['assignedGate'] as String?;
  int get myCheckIns => (_raw['myCheckIns'] as num?)?.toInt() ?? 0;

  /// The event in focus: the organiser's next one, or the officer's assigned one.
  PlannedEvent? get event {
    final event = _raw['event'];
    return event is Map<String, dynamic> ? PlannedEvent.fromJson(event) : null;
  }
}

/// A door security officer on the organiser's team.
class EventOfficer {
  final int id;

  /// pending, active, rejected or suspended.
  final String status;
  final String fullName;
  final String email;
  final String? phone;
  final String? assignedGate;
  final int? eventId;
  final String? eventTitle;
  final int checkIns;

  const EventOfficer({
    required this.id,
    required this.status,
    required this.fullName,
    required this.email,
    this.phone,
    this.assignedGate,
    this.eventId,
    this.eventTitle,
    this.checkIns = 0,
  });

  factory EventOfficer.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>? ?? const {};
    final event = json['event'];
    return EventOfficer(
      id: json['id'] as int,
      status: json['status'] as String? ?? '',
      fullName: user['fullName'] as String? ?? '',
      email: user['email'] as String? ?? '',
      phone: user['phone'] as String?,
      assignedGate: json['assignedGate'] as String?,
      eventId: event is Map ? event['id'] as int? : null,
      eventTitle: event is Map ? event['title'] as String? : null,
      checkIns: (json['checkIns'] as num?)?.toInt() ?? 0,
    );
  }

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return parts.isEmpty ? '?' : parts[0][0].toUpperCase();
  }
}
