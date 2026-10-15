import '../../../core/api/api.dart';
import 'event_models.dart';

/// Every event call to the backend. The organiser is always the one in the
/// signed-in account; a security officer only ever reaches their assigned event.
class EventApi {
  EventApi._();

  static final EventApi instance = EventApi._();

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

  PlannedEvent _event(Map<String, dynamic> reply) => PlannedEvent.fromJson(reply['event'] as Map<String, dynamic>);
  Invitation _invitation(Map<String, dynamic> reply) => Invitation.fromJson(reply['invitation'] as Map<String, dynamic>);

  /// [eventId]: the organiser's event in focus (default: the next one).
  Future<EventDashboard> dashboard({int? eventId}) async => EventDashboard(await _api.get('/api/event/dashboard', query: {'eventId': eventId}));

  // ---------------------------------------------------------------------------
  // Events
  // ---------------------------------------------------------------------------

  /// [status]: active, cancelled or completed.
  Future<Paged<PlannedEvent>> events({String? status, String? search, int page = 1}) async {
    final reply = await _api.get('/api/event/events', query: {'status': status, 'search': search, 'page': page});
    return _paged(reply, 'events', PlannedEvent.fromJson);
  }

  Future<PlannedEvent> event(int id) async => _event(await _api.get('/api/event/events/$id'));

  Future<PlannedEvent> createEvent({
    required String title,
    required String type,
    required DateTime startsAt,
    required String venue,
    required int capacity,
  }) async =>
      _event(await _api.post('/api/event/events', body: {
        'title': title.trim(),
        'type': type,
        'startsAt': startsAt.toUtc().toIso8601String(),
        'venue': venue.trim(),
        'capacity': capacity,
      }));

  /// Edits an event, or cancels / completes it with [status].
  Future<PlannedEvent> updateEvent(int id, {String? title, String? type, DateTime? startsAt, String? venue, int? capacity, String? status}) async =>
      _event(await _api.patch('/api/event/events/$id', body: {
        if (title != null) 'title': title.trim(),
        'type': ?type,
        if (startsAt != null) 'startsAt': startsAt.toUtc().toIso8601String(),
        if (venue != null) 'venue': venue.trim(),
        'capacity': ?capacity,
        'status': ?status,
      }));

  // ---------------------------------------------------------------------------
  // Invitations (the guest list)
  // ---------------------------------------------------------------------------

  /// [status]: invited, checked_in or cancelled.
  Future<Paged<Invitation>> invitations(int eventId, {String? status, String? category, String? search, int page = 1}) async {
    final reply = await _api.get(
      '/api/event/events/$eventId/invitations',
      query: {'status': status, 'category': category, 'search': search, 'page': page},
    );
    return _paged(reply, 'invitations', Invitation.fromJson);
  }

  Future<Invitation> createInvitation(int eventId, Map<String, dynamic> body) async =>
      _invitation(await _api.post('/api/event/events/$eventId/invitations', body: body));

  /// Send null for a field to clear it.
  Future<Invitation> updateInvitation(int id, Map<String, dynamic> changes) async =>
      _invitation(await _api.patch('/api/event/invitations/$id', body: changes));

  Future<Invitation> cancelInvitation(int id) async => _invitation(await _api.post('/api/event/invitations/$id/cancel'));

  // ---------------------------------------------------------------------------
  // The door
  // ---------------------------------------------------------------------------

  /// The organiser names the event; a security officer's is their assigned one.
  Future<DoorLookup> lookup(String code, {int? eventId}) async =>
      DoorLookup.fromJson(await _api.post('/api/event/gate/lookup', body: {'code': code.trim(), 'eventId': ?eventId}));

  Future<String> checkIn(int invitationId) async {
    final reply = await _api.post('/api/event/gate/invitations/$invitationId/check-in');
    return reply['message'] as String? ?? 'Checked in.';
  }

  /// Refuses entry; the invitation stays usable.
  Future<String> deny(int invitationId, {String? reason}) async {
    final reply = await _api.post(
      '/api/event/gate/invitations/$invitationId/deny',
      body: {if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim()},
    );
    return reply['message'] as String? ?? 'Entry refused.';
  }

  /// The organiser reverses a mistaken check-in.
  Future<String> undoCheckIn(int invitationId) async {
    final reply = await _api.post('/api/event/gate/invitations/$invitationId/undo');
    return reply['message'] as String? ?? 'Check-in undone.';
  }

  /// [result]: success or denied.
  Future<Paged<DoorLogEntry>> doorLogs(int eventId, {String? result, String? search, int page = 1}) async {
    final reply = await _api.get('/api/event/events/$eventId/logs', query: {'result': result, 'search': search, 'page': page});
    return _paged(reply, 'logs', DoorLogEntry.fromJson);
  }

  // ---------------------------------------------------------------------------
  // The security team (the organiser)
  // ---------------------------------------------------------------------------

  Future<Paged<EventOfficer>> officers({int? eventId, String? status, String? search, int page = 1}) async {
    final reply = await _api.get(
      '/api/event-organizer/members',
      query: {'eventId': eventId, 'status': status, 'search': search, 'page': page},
    );
    return _paged(reply, 'members', EventOfficer.fromJson);
  }

  /// Moves an officer to another event and/or sets their door. The officer is told.
  Future<void> postOfficer(int membershipId, {int? eventId, String? gate}) => _api.patch('/api/event-organizer/security/$membershipId', body: {
        'eventId': ?eventId,
        if (gate != null) 'assignedGate': gate.trim().isEmpty ? null : gate.trim(),
      });

  /// Creates a door officer for one event, with a starting password.
  Future<void> createOfficer(Map<String, dynamic> body) => _api.post('/api/event-organizer/users', body: body);

  /// [status]: active (approve), rejected or suspended.
  Future<void> reviewOfficer(int membershipId, String status) =>
      _api.patch('/api/memberships/organization/$membershipId', body: {'status': status});
}
