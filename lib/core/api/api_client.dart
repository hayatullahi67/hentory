import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../config/api_config.dart';
import 'api_exception.dart';
import 'token_store.dart';

/// The one way the app talks to the PassPoint backend.
///
/// - Adds the sign-in token to every request that needs it.
/// - When the token has expired, quietly gets a new one and repeats the
///   request, so the user never notices.
/// - Turns every failure into an [ApiException] with a message that can be
///   shown as it is.
/// - Tells the app (through [onSessionEnded]) when the user must sign in
///   again, so it can return to the login screen.
class ApiClient {
  ApiClient({http.Client? httpClient, TokenStore? tokenStore, String? baseUrl, Duration? timeout})
      : _http = httpClient ?? http.Client(),
        _tokens = tokenStore ?? SecureTokenStore(),
        _baseUrl = (baseUrl ?? ApiConfig.baseUrl).replaceAll(RegExp(r'/+$'), ''),
        _timeout = timeout ?? ApiConfig.timeout;

  /// The client the whole app shares.
  static final ApiClient instance = ApiClient();

  final http.Client _http;
  final TokenStore _tokens;
  final String _baseUrl;
  final Duration _timeout;

  TokenPair? _session;
  bool _sessionLoaded = false;
  Future<bool>? _refreshing;

  final _sessionEnded = StreamController<void>.broadcast();
  final _passwordChangeRequired = StreamController<void>.broadcast();

  /// Fires when the saved sign-in has ended and the user must sign in again.
  Stream<void> get onSessionEnded => _sessionEnded.stream;

  /// Fires when the account must choose its own password before doing anything
  /// else (an admin created it or reset its password).
  Stream<void> get onPasswordChangeRequired => _passwordChangeRequired.stream;

  // ---------------------------------------------------------------------------
  // Session
  // ---------------------------------------------------------------------------

  /// True when tokens from an earlier sign-in are saved on the phone.
  Future<bool> hasSession() async => (await _loadSession()) != null;

  /// Saves the tokens from a sign-in, sign-up or account switch. Accepts the
  /// backend's reply as it is.
  Future<void> saveSession(Map<String, dynamic> reply) async {
    final access = reply['accessToken'];
    final refresh = reply['refreshToken'];
    if (access is! String || refresh is! String) return;
    _session = TokenPair(accessToken: access, refreshToken: refresh);
    _sessionLoaded = true;
    await _tokens.write(_session!);
  }

  /// The refresh token, needed to sign out of this phone.
  Future<String?> get refreshToken async => (await _loadSession())?.refreshToken;

  /// Forgets the tokens on this phone.
  Future<void> clearSession() async {
    _session = null;
    _sessionLoaded = true;
    await _tokens.clear();
  }

  Future<TokenPair?> _loadSession() async {
    if (!_sessionLoaded) {
      _session = await _tokens.read();
      _sessionLoaded = true;
    }
    return _session;
  }

  // ---------------------------------------------------------------------------
  // Requests
  // ---------------------------------------------------------------------------

  Future<Map<String, dynamic>> get(String path, {Map<String, Object?>? query, bool auth = true}) =>
      _json('GET', path, query: query, auth: auth);

  Future<Map<String, dynamic>> post(String path, {Object? body, bool auth = true}) =>
      _json('POST', path, body: body ?? const {}, auth: auth);

  Future<Map<String, dynamic>> patch(String path, {Object? body, bool auth = true}) =>
      _json('PATCH', path, body: body ?? const {}, auth: auth);

  Future<Map<String, dynamic>> delete(String path, {Object? body, bool auth = true}) =>
      _json('DELETE', path, body: body, auth: auth);

  /// Uploads one picture as `multipart/form-data` in the field `photo`.
  Future<Map<String, dynamic>> uploadPhoto(String path, {required Uint8List bytes, required String fileName}) async {
    final response = await _send(
      () {
        final request = http.MultipartRequest('POST', _uri(path));
        request.files.add(http.MultipartFile.fromBytes('photo', bytes, filename: fileName, contentType: _imageType(fileName)));
        return request;
      },
      auth: true,
    );
    return _decode(response);
  }

  /// Downloads a picture (profile or student photo), which needs the token.
  Future<Uint8List> getBytes(String path) async {
    final response = await _send(() => http.Request('GET', _uri(path)), auth: true);
    if (response.statusCode >= 200 && response.statusCode < 300) return response.bodyBytes;
    throw ApiException.fromResponse(response.statusCode, _tryJson(response.body));
  }

  Future<Map<String, dynamic>> _json(
    String method,
    String path, {
    Map<String, Object?>? query,
    Object? body,
    required bool auth,
  }) async {
    final response = await _send(
      () {
        final request = http.Request(method, _uri(path, query));
        request.headers['Accept'] = 'application/json';
        if (body != null) {
          request.headers['Content-Type'] = 'application/json';
          request.body = jsonEncode(body);
        }
        return request;
      },
      auth: auth,
    );
    return _decode(response);
  }

  /// Sends a request; on an expired token, renews it once and sends again.
  Future<http.Response> _send(http.BaseRequest Function() build, {required bool auth}) async {
    var response = await _attempt(build, auth: auth);
    if (auth && response.statusCode == 401) {
      if (await _renewSession()) {
        response = await _attempt(build, auth: auth);
      } else {
        throw const ApiException.sessionEnded();
      }
      if (response.statusCode == 401) {
        await _endSession();
        throw const ApiException.sessionEnded();
      }
    }
    return response;
  }

  Future<http.Response> _attempt(http.BaseRequest Function() build, {required bool auth}) async {
    final request = build();
    if (auth) {
      final session = await _loadSession();
      if (session == null) {
        _sessionEnded.add(null);
        throw const ApiException.sessionEnded();
      }
      request.headers['Authorization'] = 'Bearer ${session.accessToken}';
    }
    try {
      final streamed = await _http.send(request).timeout(_timeout);
      return await http.Response.fromStream(streamed).timeout(_timeout);
    } on TimeoutException {
      throw const ApiException.timeout();
    } on ApiException {
      rethrow;
    } catch (_) {
      // No connection, DNS failure, connection reset and the like.
      throw const ApiException.network();
    }
  }

  /// Gets a new token pair with the refresh token. Several requests failing
  /// at once share one renewal.
  Future<bool> _renewSession() {
    return _refreshing ??= _doRenew().whenComplete(() => _refreshing = null);
  }

  Future<bool> _doRenew() async {
    final session = await _loadSession();
    if (session == null) {
      await _endSession();
      return false;
    }
    final http.Response response;
    try {
      response = await _attempt(
        () {
          final request = http.Request('POST', _uri('/api/auth/refresh'));
          request.headers['Content-Type'] = 'application/json';
          request.body = jsonEncode({'refreshToken': session.refreshToken});
          return request;
        },
        auth: false,
      );
    } on ApiException catch (error) {
      // No internet is not a reason to sign the user out.
      if (error.isNetworkProblem) rethrow;
      await _endSession();
      return false;
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      await saveSession(_decode(response));
      return true;
    }
    // A busy or failing server, or too many requests, says nothing about the
    // sign-in itself: keep the user signed in and let them try again.
    if (response.statusCode == 429 || response.statusCode >= 500) {
      throw ApiException.fromResponse(response.statusCode, _tryJson(response.body));
    }
    await _endSession();
    return false;
  }

  Future<void> _endSession() async {
    await clearSession();
    _sessionEnded.add(null);
  }

  Map<String, dynamic> _decode(http.Response response) {
    final body = _tryJson(response.body);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body is Map<String, dynamic> ? body : <String, dynamic>{};
    }
    final error = ApiException.fromResponse(response.statusCode, body);
    if (error.code == 'PASSWORD_CHANGE_REQUIRED') _passwordChangeRequired.add(null);
    throw error;
  }

  Object? _tryJson(String text) {
    if (text.isEmpty) return null;
    try {
      return jsonDecode(text);
    } catch (_) {
      return null;
    }
  }

  Uri _uri(String path, [Map<String, Object?>? query]) {
    final cleaned = <String, String>{
      for (final entry in (query ?? const <String, Object?>{}).entries)
        if (entry.value != null && entry.value.toString().isNotEmpty) entry.key: entry.value.toString(),
    };
    return Uri.parse('$_baseUrl$path').replace(queryParameters: cleaned.isEmpty ? null : cleaned);
  }

  static MediaType? _imageType(String fileName) {
    final name = fileName.toLowerCase();
    if (name.endsWith('.png')) return MediaType('image', 'png');
    if (name.endsWith('.webp')) return MediaType('image', 'webp');
    return MediaType('image', 'jpeg');
  }
}
