import '../../../core/api/api.dart';
import 'estate_models.dart';

/// Every estate call to the backend. The estate is always the one in the
/// signed-in account; nothing here sends it.
class EstateApi {
  EstateApi._();

  static final EstateApi instance = EstateApi._();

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

  // ---------------------------------------------------------------------------
  // Everyone in the estate
  // ---------------------------------------------------------------------------

  Future<EstateDashboard> dashboard() async => EstateDashboard(await _api.get('/api/estate/dashboard'));

  /// [status]: active, expired, checked_in, checked_out or revoked.
  Future<Paged<VisitorPass>> passes({String? status, String? search, int page = 1}) async {
    final reply = await _api.get('/api/estate/passes', query: {'status': status, 'search': search, 'page': page});
    return _paged(reply, 'passes', VisitorPass.fromJson);
  }

  /// [action]: entry or exit. [result]: success or denied.
  Future<Paged<GateLogEntry>> logs({String? action, String? result, String? search, int page = 1}) async {
    final reply = await _api.get(
      '/api/estate/logs',
      query: {'action': action, 'result': result, 'search': search, 'page': page},
    );
    return _paged(reply, 'logs', GateLogEntry.fromJson);
  }

  Future<Paged<EstateNotice>> notices({int page = 1}) async {
    final reply = await _api.get('/api/estate/notices', query: {'page': page});
    return _paged(reply, 'notices', EstateNotice.fromJson);
  }

  // ---------------------------------------------------------------------------
  // Visitor codes (residents and the admin)
  // ---------------------------------------------------------------------------

  /// A resident's code is always for their own house; the admin passes [houseId].
  Future<VisitorPass> createPass({
    required String visitorName,
    String? phone,
    required PassPurpose purpose,
    required DateTime validFrom,
    required DateTime validTo,
    int? houseId,
  }) async {
    final reply = await _api.post('/api/estate/passes', body: {
      'visitorName': visitorName.trim(),
      if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
      'purpose': purpose.key,
      'validFrom': validFrom.toUtc().toIso8601String(),
      'validTo': validTo.toUtc().toIso8601String(),
      'houseId': ?houseId,
    });
    return VisitorPass.fromJson(reply['pass'] as Map<String, dynamic>);
  }

  Future<VisitorPass> revokePass(int passId) async {
    final reply = await _api.post('/api/estate/passes/$passId/revoke');
    return VisitorPass.fromJson(reply['pass'] as Map<String, dynamic>);
  }

  /// A new exit code for a visitor who is inside; any earlier one stops working.
  Future<VisitorPass> createExitCode(int passId) async {
    final reply = await _api.post('/api/estate/passes/$passId/exit-code');
    return VisitorPass.fromJson(reply['pass'] as Map<String, dynamic>);
  }

  // ---------------------------------------------------------------------------
  // The gate (security officers)
  // ---------------------------------------------------------------------------

  /// Checks a scanned QR or a typed code. Nothing is let in yet.
  Future<GateLookup> lookup(String code) async {
    return GateLookup.fromJson(await _api.post('/api/estate/gate/lookup', body: {'code': code.trim()}));
  }

  /// Lets the visitor in. Fails if the code stopped being valid meanwhile.
  Future<String> admit(int passId) async {
    final reply = await _api.post('/api/estate/gate/passes/$passId/admit');
    return reply['message'] as String? ?? 'Checked in.';
  }

  Future<String> deny(int passId, {String? reason}) async {
    final reply = await _api.post(
      '/api/estate/gate/passes/$passId/deny',
      body: {if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim()},
    );
    return reply['message'] as String? ?? 'Entry refused.';
  }

  /// Lets the visitor out with the exit code (typed or scanned) they showed.
  Future<String> letOut(int passId, String exitCode) async {
    final reply = await _api.post('/api/estate/gate/passes/$passId/let-out', body: {'code': exitCode.trim()});
    return reply['message'] as String? ?? 'The visitor has left.';
  }

  /// Checks a visitor out without an exit code. The reason is required.
  Future<String> checkOut(int passId, {required String reason}) async {
    final reply = await _api.post('/api/estate/gate/passes/$passId/checkout', body: {'reason': reason.trim()});
    return reply['message'] as String? ?? 'Checked out.';
  }

  // ---------------------------------------------------------------------------
  // Estate admin
  // ---------------------------------------------------------------------------

  Future<List<EstateStreet>> streets() async {
    final reply = await _api.get('/api/estate-admin/streets');
    final list = reply['streets'];
    return list is List ? list.whereType<Map<String, dynamic>>().map(EstateStreet.fromJson).toList() : const [];
  }

  /// Adds a street, optionally with its houses in one go.
  Future<void> addStreet(String name, {List<String> houses = const []}) async {
    await _api.post('/api/estate-admin/streets', body: {
      'name': name.trim(),
      if (houses.isNotEmpty) 'houses': houses,
    });
  }

  /// Returns how many were added and how many already existed.
  Future<(int added, int skipped)> addHouses(int streetId, List<String> houses) async {
    final reply = await _api.post('/api/estate-admin/streets/$streetId/houses', body: {'houses': houses});
    return ((reply['added'] as num?)?.toInt() ?? 0, (reply['skipped'] as num?)?.toInt() ?? 0);
  }

  Future<void> deleteHouse(int houseId) => _api.delete('/api/estate-admin/houses/$houseId');

  Future<void> deleteStreet(int streetId) => _api.delete('/api/estate-admin/streets/$streetId');

  /// [role]: resident or estate_security. [status]: pending, active, rejected or suspended.
  Future<Paged<EstateMember>> members({String? role, String? status, int? streetId, String? search, int page = 1}) async {
    final reply = await _api.get('/api/estate-admin/members', query: {
      'role': role,
      'status': status,
      'streetId': streetId,
      'search': search,
      'page': page,
    });
    return _paged(reply, 'members', EstateMember.fromJson);
  }

  /// Posts a security officer to a gate and shift. Send an empty text to clear one.
  Future<void> postSecurity(int membershipId, {String? gate, String? shift}) async {
    await _api.patch('/api/estate-admin/security/$membershipId', body: {
      if (gate != null) 'assignedGate': gate.trim().isEmpty ? null : gate.trim(),
      if (shift != null) 'shift': shift.trim().isEmpty ? null : shift.trim(),
    });
  }

  /// Creates a resident or security officer with a starting password. They
  /// choose their own password at first sign-in.
  Future<void> createUser(Map<String, dynamic> body) => _api.post('/api/estate-admin/users', body: body);

  Future<void> postNotice({required String title, required String message}) =>
      _api.post('/api/estate-admin/notices', body: {'title': title.trim(), 'message': message.trim()});

  Future<void> deleteNotice(int noticeId) => _api.delete('/api/estate-admin/notices/$noticeId');

  // ---------------------------------------------------------------------------
  // Approvals (the admin)
  // ---------------------------------------------------------------------------

  /// Registrations waiting for the admin (residents and security officers).
  Future<List<EstateMember>> pendingRegistrations() async {
    final reply = await _api.get('/api/memberships/organization', query: {'status': 'pending'});
    final list = reply['memberships'];
    return list is List ? list.whereType<Map<String, dynamic>>().map(EstateMember.fromJson).toList() : const [];
  }

  /// [status]: active (approve), rejected or suspended.
  Future<void> reviewRegistration(int membershipId, String status) =>
      _api.patch('/api/memberships/organization/$membershipId', body: {'status': status});

  Future<List<ChangeRequest>> changeRequests() async {
    final reply = await _api.get('/api/memberships/organization/change-requests');
    final list = reply['changeRequests'];
    return list is List ? list.whereType<Map<String, dynamic>>().map(ChangeRequest.fromJson).toList() : const [];
  }

  Future<void> decideChangeRequest(int membershipId, {required bool approve}) => _api.patch(
        '/api/memberships/organization/$membershipId/change-request',
        body: {'decision': approve ? 'approve' : 'reject'},
      );
}
