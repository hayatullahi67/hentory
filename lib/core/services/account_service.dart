import 'package:flutter/foundation.dart';
import '../api/api.dart';
import '../constants/enums.dart';
import '../models/account_models.dart';
import 'notification_service.dart';
import 'photo_cache.dart';
import 'push_service.dart';

/// The signed-in user and their accounts (memberships), kept in step with
/// the backend. Every sign-in, sign-up, account switch and sign-out goes
/// through here.
class AccountService extends ChangeNotifier {
  AccountService._() {
    // A session that ended on the backend leaves nobody signed in here either.
    _api.onSessionEnded.listen((_) => _forgetUser());
  }

  static final AccountService instance = AccountService._();

  final ApiClient _api = ApiClient.instance;

  AppUser? _user;
  List<Membership> _memberships = const [];
  Membership? _active;

  /// The signed-in person, or null when nobody is signed in.
  AppUser? get user => _user;

  /// Every account the user has, including pending and suspended ones.
  List<Membership> get memberships => List.unmodifiable(_memberships);

  /// The account this session is acting as, or null until one is chosen.
  Membership? get activeMembership => _active;

  bool get isSignedIn => _user != null;

  /// Name of the signed-in user when they are acting as [role], otherwise [fallback].
  String nameForRole(UserRole role, {required String fallback}) {
    final user = _user;
    if (user == null) return fallback;
    if (role == UserRole.superAdmin) return user.isSuperAdmin ? user.fullName : fallback;
    return _active?.role == role ? user.fullName : fallback;
  }

  // ---------------------------------------------------------------------------
  // Signing in and out
  // ---------------------------------------------------------------------------

  /// Restores the sign-in saved on the phone. Returns false when there is none
  /// or it has ended.
  Future<bool> restore() async {
    if (!await _api.hasSession()) return false;
    try {
      await refreshProfile();
      return true;
    } on ApiException catch (error) {
      if (error.code == 'SESSION_ENDED') return false;
      rethrow;
    }
  }

  /// Signs in with an email or phone number and a password.
  Future<void> login({required String identifier, required String password}) async {
    final reply = await _api.post(
      '/api/auth/login',
      body: {'identifier': identifier.trim(), 'password': password},
      auth: false,
    );
    await _api.saveSession(reply);
    _apply(reply);
  }

  /// Creates an account (or adds a registration to an existing one, when the
  /// email is already registered and the password matches). Returns true when
  /// the user must now type the code sent to their email.
  Future<bool> register(Map<String, dynamic> body) async {
    final reply = await _api.post('/api/auth/register', body: body, auth: false);
    await _api.saveSession(reply);
    _apply(reply);
    return reply['emailVerificationRequired'] as bool? ?? false;
  }

  /// Opens one of the user's accounts.
  Future<void> selectMembership(int membershipId) async {
    final reply = await _api.post('/api/auth/select-membership', body: {'membershipId': membershipId});
    await _api.saveSession(reply);
    _apply(reply);
  }

  /// Reloads the user and their accounts from the backend.
  Future<void> refreshProfile() async {
    final reply = await _api.get('/api/auth/me');
    _apply(reply);
  }

  /// Signs out of this phone.
  Future<void> logout() async {
    await PushService.instance.unregisterDevice();
    final refreshToken = await _api.refreshToken;
    if (refreshToken != null) {
      try {
        await _api.post('/api/auth/logout', body: {'refreshToken': refreshToken}, auth: false);
      } on ApiException {
        // Signed out here regardless; the backend session simply expires.
      }
    }
    await _clear();
  }

  /// Signs out of every phone and computer this account is signed in on.
  Future<void> logoutEverywhere() async {
    await PushService.instance.unregisterDevice();
    try {
      await _api.post('/api/auth/logout-all');
    } on ApiException {
      // Still sign out here.
    }
    await _clear();
  }

  /// Forgets the user on this phone without telling the backend (used when the
  /// session has already ended).
  Future<void> forget() => _clear();

  Future<void> _clear() async {
    await _api.clearSession();
    _forgetUser();
  }

  /// Nobody is signed in any more: drop everything kept about the last user.
  void _forgetUser() {
    _user = null;
    _memberships = const [];
    _active = null;
    NotificationService.instance.reset();
    PhotoCache.clear();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Email codes and passwords
  // ---------------------------------------------------------------------------

  /// Confirms the email address with the 6-digit code that was sent to it.
  Future<void> verifyEmail(String code) async {
    final reply = await _api.post('/api/auth/verify-email', body: {'code': code.trim()});
    _apply(reply);
  }

  /// Sends a new confirmation code. Returns the backend's message.
  Future<String> resendVerificationCode() async {
    final reply = await _api.post('/api/auth/verify-email/resend');
    return reply['message'] as String? ?? 'We sent you a new code.';
  }

  /// Emails a reset code, if the address belongs to an account.
  Future<String> forgotPassword(String email) async {
    final reply = await _api.post('/api/auth/forgot-password', body: {'email': email.trim()}, auth: false);
    return reply['message'] as String? ?? 'If that email has an account, we sent it a code.';
  }

  /// Sets a new password with the code from the reset email.
  Future<String> resetPassword({required String email, required String code, required String newPassword}) async {
    final reply = await _api.post(
      '/api/auth/reset-password',
      body: {'email': email.trim(), 'code': code.trim(), 'newPassword': newPassword},
      auth: false,
    );
    return reply['message'] as String? ?? 'Your password has been reset.';
  }

  /// Changes the password of the signed-in user. Other phones and computers
  /// are signed out; this one stays signed in.
  Future<void> changePassword({required String currentPassword, required String newPassword}) async {
    await _api.post(
      '/api/profile/change-password',
      body: {'currentPassword': currentPassword, 'newPassword': newPassword},
    );
    await refreshProfile();
  }

  // ---------------------------------------------------------------------------
  // Profile
  // ---------------------------------------------------------------------------

  /// Saves profile changes. Which fields are accepted depends on the account
  /// being used (an estate admin can rename the estate, a resident can ask to
  /// move house...). Returns the backend's message, which says when a change
  /// is waiting for an admin.
  Future<String> updateProfile(Map<String, dynamic> changes) async {
    final reply = await _api.patch('/api/profile', body: changes);
    _apply(reply);
    return reply['message'] as String? ?? 'Your profile has been updated.';
  }

  /// Step one of changing the sign-in email: sends a code to the new address.
  Future<String> requestEmailChange({required String newEmail, required String currentPassword}) async {
    final reply = await _api.post(
      '/api/profile/change-email',
      body: {'newEmail': newEmail.trim(), 'currentPassword': currentPassword},
    );
    return reply['message'] as String? ?? 'We sent a code to your new email address.';
  }

  /// Step two: the code from the new address makes the change.
  Future<String> confirmEmailChange(String code) async {
    final reply = await _api.post('/api/profile/change-email/confirm', body: {'code': code.trim()});
    _apply(reply);
    return reply['message'] as String? ?? 'Your email address has been changed.';
  }

  /// Uploads a new profile picture (JPG, PNG or WebP, up to 4 MB).
  Future<void> uploadPhoto(Uint8List bytes, String fileName) async {
    final reply = await _api.uploadPhoto('/api/profile/photo', bytes: bytes, fileName: fileName);
    _apply(reply);
  }

  /// Removes the profile picture.
  Future<void> removePhoto() async {
    final reply = await _api.delete('/api/profile/photo');
    _apply(reply);
  }

  /// Loads a backend reply without a network call. Only for the automated tests.
  @visibleForTesting
  void debugApply(Map<String, dynamic> reply) => _apply(reply);

  // ---------------------------------------------------------------------------

  void _apply(Map<String, dynamic> reply) {
    final user = reply['user'];
    if (user is Map<String, dynamic>) _user = AppUser.fromJson(user);

    final memberships = reply['memberships'];
    if (memberships is List) {
      _memberships = memberships
          .whereType<Map<String, dynamic>>()
          .map(Membership.fromJson)
          .whereType<Membership>()
          .toList();
    }

    if (reply.containsKey('activeMembership')) {
      final active = reply['activeMembership'];
      _active = active is Map<String, dynamic> ? Membership.fromJson(active) : null;
    }
    notifyListeners();
  }
}
