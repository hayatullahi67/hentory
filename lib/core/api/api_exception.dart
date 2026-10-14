/// A request to the backend that did not succeed.
///
/// [message] is always safe to show to the user. [code] is the backend's
/// error code (for example `INVALID_CREDENTIALS`), which screens use to react
/// to specific cases.
class ApiException implements Exception {
  final int statusCode;
  final String code;
  final String message;
  final Map<String, dynamic> details;

  const ApiException({
    required this.statusCode,
    required this.code,
    required this.message,
    this.details = const {},
  });

  /// No answer at all: no internet, or the server could not be reached.
  const ApiException.network()
      : statusCode = 0,
        code = 'NETWORK_ERROR',
        message = 'Could not reach PassPoint. Check your internet connection and try again.',
        details = const {};

  /// The server took too long to answer.
  const ApiException.timeout()
      : statusCode = 0,
        code = 'TIMEOUT',
        message = 'PassPoint is taking too long to answer. Please try again.',
        details = const {};

  /// The saved sign-in has ended (signed out elsewhere, password changed,
  /// account suspended or simply expired). The user must sign in again.
  const ApiException.sessionEnded()
      : statusCode = 401,
        code = 'SESSION_ENDED',
        message = 'Your session has ended. Please sign in again.',
        details = const {};

  /// Builds the exception from the backend's error body:
  /// `{ "error": { "code": "...", "message": "...", "details": {...} } }`.
  factory ApiException.fromResponse(int statusCode, Object? body) {
    final error = body is Map<String, dynamic> ? body['error'] : null;
    if (error is Map<String, dynamic>) {
      final details = error['details'];
      final fields = details is Map<String, dynamic> ? details['fields'] : null;
      // For a form the first field problem is more useful than the general message.
      final firstField = fields is Map && fields.isNotEmpty ? fields.values.first?.toString() : null;
      return ApiException(
        statusCode: statusCode,
        code: error['code'] as String? ?? 'UNKNOWN_ERROR',
        message: _friendly(statusCode, firstField ?? error['message'] as String?),
        details: details is Map<String, dynamic> ? details : const {},
      );
    }
    return ApiException(statusCode: statusCode, code: 'UNKNOWN_ERROR', message: _friendly(statusCode, null));
  }

  static String _friendly(int statusCode, String? fromServer) {
    if (statusCode >= 500) return 'Something went wrong on our side. Please try again.';
    if (fromServer != null && fromServer.isNotEmpty) return fromServer;
    if (statusCode == 429) return 'Too many attempts. Please wait a moment and try again.';
    if (statusCode == 403) return 'You are not allowed to do this.';
    if (statusCode == 404) return 'That could not be found.';
    return 'Something went wrong. Please try again.';
  }

  /// Field-by-field problems for a form, when the backend sent them
  /// (for example `{"email": "Enter a valid email"}`).
  Map<String, String> get fieldErrors {
    final fields = details['fields'];
    if (fields is! Map) return const {};
    return fields.map((key, value) => MapEntry(key.toString(), value is List ? value.join(' ') : value.toString()));
  }

  bool get isNetworkProblem => statusCode == 0;

  @override
  String toString() => 'ApiException($statusCode $code: $message)';
}
