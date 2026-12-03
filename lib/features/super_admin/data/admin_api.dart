import 'dart:typed_data';

import '../../../core/api/api.dart';
import 'admin_models.dart';

/// Every super admin call to the backend. Only a platform super admin can
/// use these; the backend checks it on every request.
class AdminApi {
  AdminApi._();

  static final AdminApi instance = AdminApi._();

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

  Future<PlatformDashboard> dashboard() async => PlatformDashboard.fromJson(await _api.get('/api/admin/dashboard'));

  /// [type]: estate, school or event. [status]: pending, active, suspended or rejected.
  Future<Paged<PlatformOrganization>> organizations({String? type, String? status, String? search, int page = 1}) async {
    final reply = await _api.get('/api/admin/organizations', query: {'type': type, 'status': status, 'search': search, 'page': page});
    return _paged(reply, 'organizations', PlatformOrganization.fromJson);
  }

  Future<OrganizationDetails> organization(int id) async =>
      OrganizationDetails.fromJson(await _api.get('/api/admin/organizations/$id'));

  /// [status]: active (activate), suspended or rejected. Its admin is told.
  /// When activating, an optional plan expiration can be supplied.
  Future<void> setOrganizationStatus(
    int id,
    String status, {
    DateTime? expiresAt,
    int? durationValue,
    String? durationUnit,
  }) =>
      _api.patch(
        '/api/admin/organizations/$id/status',
        body: {
          'status': status,
          if (expiresAt != null) 'expiresAt': expiresAt.toUtc().toIso8601String(),
          'durationValue': ?durationValue,
          'durationUnit': ?durationUnit,
        },
      );

  /// [status]: active or suspended.
  Future<Paged<PlatformUser>> users({String? status, String? search, int page = 1}) async {
    final reply = await _api.get('/api/admin/users', query: {'status': status, 'search': search, 'page': page});
    return _paged(reply, 'users', PlatformUser.fromJson);
  }

  Future<PlatformUser> user(int id) async {
    final reply = await _api.get('/api/admin/users/$id');
    return PlatformUser.fromJson(reply['user'] as Map<String, dynamic>);
  }

  /// Suspending signs the user out everywhere at once.
  Future<PlatformUser> setUserStatus(int id, String status) async {
    final reply = await _api.patch('/api/admin/users/$id/status', body: {'status': status});
    return PlatformUser.fromJson(reply['user'] as Map<String, dynamic>);
  }

  /// Gives the user a temporary password. Nobody can read their old one; they
  /// must choose a new one at their next sign-in.
  Future<String> resetPassword(int id, String temporaryPassword) async {
    final reply = await _api.post('/api/admin/users/$id/reset-password', body: {'newPassword': temporaryPassword});
    return reply['message'] as String? ?? 'Password reset.';
  }

  /// [action]: an exact action, or a prefix ending in a dot such as "login.".
  Future<Paged<AuditEntry>> auditLogs({String? action, String? search, int page = 1}) async {
    final reply = await _api.get('/api/admin/audit-logs', query: {'action': action, 'search': search, 'page': page});
    return _paged(reply, 'logs', AuditEntry.fromJson);
  }

  /// The same filters as a CSV file (newest 5000 rows).
  Future<Uint8List> exportAuditLogs({String? action, String? search}) {
    final query = <String>[
      if (action != null) 'action=${Uri.encodeQueryComponent(action)}',
      if (search != null) 'search=${Uri.encodeQueryComponent(search)}',
    ];
    return _api.getBytes('/api/admin/audit-logs/export${query.isEmpty ? '' : '?${query.join('&')}'}');
  }

  /// [result]: success or denied.
  Future<Paged<PlatformGateEntry>> gateLogs({String? result, int? organizationId, int page = 1}) async {
    final reply = await _api.get('/api/admin/gate-logs', query: {'result': result, 'organizationId': organizationId, 'page': page});
    return _paged(reply, 'logs', PlatformGateEntry.fromJson);
  }

  Future<List<PlatformSetting>> settings() async => PlatformSetting.fromJson(await _api.get('/api/admin/settings'));

  Future<List<PlatformSetting>> updateSettings(Map<String, int> changes) async =>
      PlatformSetting.fromJson(await _api.patch('/api/admin/settings', body: changes));
}
