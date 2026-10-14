import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The two sign-in tokens the backend hands out.
///
/// The access token is short-lived (15 minutes) and goes with every request.
/// The refresh token lasts much longer and is used only to get a new pair.
class TokenPair {
  final String accessToken;
  final String refreshToken;

  const TokenPair({required this.accessToken, required this.refreshToken});
}

/// Keeps the tokens between app launches.
abstract class TokenStore {
  Future<TokenPair?> read();
  Future<void> write(TokenPair tokens);
  Future<void> clear();
}

/// Keeps the tokens in the phone's encrypted storage (Android Keystore,
/// iOS Keychain), never in plain files.
class SecureTokenStore implements TokenStore {
  static const _accessKey = 'passpoint.accessToken';
  static const _refreshKey = 'passpoint.refreshToken';

  final FlutterSecureStorage _storage;

  SecureTokenStore([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  @override
  Future<TokenPair?> read() async {
    final access = await _storage.read(key: _accessKey);
    final refresh = await _storage.read(key: _refreshKey);
    if (access == null || refresh == null) return null;
    return TokenPair(accessToken: access, refreshToken: refresh);
  }

  @override
  Future<void> write(TokenPair tokens) async {
    await _storage.write(key: _accessKey, value: tokens.accessToken);
    await _storage.write(key: _refreshKey, value: tokens.refreshToken);
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
  }
}

/// Keeps the tokens in memory only. Used by the automated tests.
class MemoryTokenStore implements TokenStore {
  TokenPair? _tokens;

  MemoryTokenStore([this._tokens]);

  @override
  Future<TokenPair?> read() async => _tokens;

  @override
  Future<void> write(TokenPair tokens) async => _tokens = tokens;

  @override
  Future<void> clear() async => _tokens = null;
}
