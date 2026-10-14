import 'package:flutter/material.dart';
import '../constants/enums.dart';
import '../theme/app_colors.dart';

class AccountSession {
  final String id;
  final String fullName;
  final String email;
  final UserRole role;
  final String organizationName;
  final String detail;
  final Color avatarColor;
  final DateTime lastActive;

  const AccountSession({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    required this.organizationName,
    required this.detail,
    required this.avatarColor,
    required this.lastActive,
  });

  AccountSession copyWith({
    String? id,
    String? fullName,
    String? email,
    UserRole? role,
    String? organizationName,
    String? detail,
    Color? avatarColor,
    DateTime? lastActive,
  }) {
    return AccountSession(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      role: role ?? this.role,
      organizationName: organizationName ?? this.organizationName,
      detail: detail ?? this.detail,
      avatarColor: avatarColor ?? this.avatarColor,
      lastActive: lastActive ?? this.lastActive,
    );
  }

  String get initials {
    final parts = fullName.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    } else if (parts.isNotEmpty && parts[0].isNotEmpty) {
      return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
    }
    return 'PP';
  }
}

class AccountService extends ChangeNotifier {
  AccountService._internal() {
    _initializeMockAccounts();
  }

  static final AccountService instance = AccountService._internal();

  final List<AccountSession> _savedAccounts = [];
  String _activeAccountId = 'acc_resident_ola';

  List<AccountSession> get savedAccounts => List.unmodifiable(_savedAccounts);
  String get activeAccountId => _activeAccountId;

  AccountSession get currentAccount {
    return _savedAccounts.firstWhere(
      (a) => a.id == _activeAccountId,
      orElse: () => _savedAccounts.first,
    );
  }

  /// Name of the signed-in user when they hold [role], otherwise [fallback].
  String nameForRole(UserRole role, {required String fallback}) {
    final account = currentAccount;
    return account.role == role ? account.fullName : fallback;
  }

  void _initializeMockAccounts() {
    _savedAccounts.addAll([
      AccountSession(
        id: 'acc_resident_ola',
        fullName: 'Ola Oladimeji',
        email: 'ola@passpoint.com',
        role: UserRole.resident,
        organizationName: 'Emerald Court Estate',
        detail: 'Block B • Unit 24',
        avatarColor: AppColors.primaryGold,
        lastActive: DateTime.now(),
      ),
      AccountSession(
        id: 'acc_admin_sarah',
        fullName: 'Sarah Jenkins',
        email: 'sarah@emerald.com',
        role: UserRole.estateAdmin,
        organizationName: 'Emerald Court Estate',
        detail: 'Estate Operations Manager',
        avatarColor: const Color(0xFF2563EB),
        lastActive: DateTime.now().subtract(const Duration(minutes: 15)),
      ),
      AccountSession(
        id: 'acc_parent_ola',
        fullName: 'Ola Oladimeji',
        email: 'ola.parent@passpoint.com',
        role: UserRole.parent,
        organizationName: 'Apex Academy',
        detail: 'Parent of David & Sarah',
        avatarColor: const Color(0xFF059669),
        lastActive: DateTime.now().subtract(const Duration(hours: 1)),
      ),
      AccountSession(
        id: 'acc_school_marcus',
        fullName: 'Dr. Marcus Vance',
        email: 'principal@apex.com',
        role: UserRole.schoolAdmin,
        organizationName: 'Apex Academy',
        detail: 'Campus Administrator',
        avatarColor: const Color(0xFF7C3AED),
        lastActive: DateTime.now().subtract(const Duration(hours: 3)),
      ),
      AccountSession(
        id: 'acc_teacher_michael',
        fullName: 'Mr. Michael Johnson',
        email: 'michael@apex.com',
        role: UserRole.teacher,
        organizationName: 'Apex Academy',
        detail: 'Lead Teacher • Primary 3',
        avatarColor: const Color(0xFFD97706),
        lastActive: DateTime.now().subtract(const Duration(hours: 5)),
      ),
      AccountSession(
        id: 'acc_event_david',
        fullName: 'David Vance',
        email: 'david@techfest.org',
        role: UserRole.eventOrganizer,
        organizationName: 'Lagos Tech Summit 2026',
        detail: 'Lead Organizer & Coordinator',
        avatarColor: const Color(0xFFDC2626),
        lastActive: DateTime.now().subtract(const Duration(days: 1)),
      ),
      AccountSession(
        id: 'acc_sec_estate',
        fullName: 'Officer Mike Johnson',
        email: 'mike.sec@emerald.com',
        role: UserRole.estateSecurity,
        organizationName: 'Emerald Court Estate',
        detail: 'Gate 1 Lead Security Officer',
        avatarColor: const Color(0xFF0284C7),
        lastActive: DateTime.now().subtract(const Duration(minutes: 5)),
      ),
      AccountSession(
        id: 'acc_sec_school',
        fullName: 'Officer David Adeleke',
        email: 'david.sec@apex.com',
        role: UserRole.schoolSecurity,
        organizationName: 'Apex Academy',
        detail: 'Campus Main Gate Officer',
        avatarColor: const Color(0xFF10B981),
        lastActive: DateTime.now().subtract(const Duration(minutes: 10)),
      ),
      AccountSession(
        id: 'acc_sec_event',
        fullName: 'Officer Sam Okon',
        email: 'sam.sec@techfest.org',
        role: UserRole.eventSecurity,
        organizationName: 'Lagos Tech Summit 2026',
        detail: 'Access Control Gate 1 Lead',
        avatarColor: const Color(0xFFE11D48),
        lastActive: DateTime.now().subtract(const Duration(minutes: 20)),
      ),
      AccountSession(
        id: 'acc_super_alex',
        fullName: 'Alexander Wright',
        email: 'alex@passpoint.com',
        role: UserRole.superAdmin,
        organizationName: 'PassPoint Global',
        detail: 'Super Administrator',
        avatarColor: const Color(0xFF0F172A),
        lastActive: DateTime.now().subtract(const Duration(days: 2)),
      ),
    ]);
  }

  void switchAccount(String accountId) {
    if (_savedAccounts.any((a) => a.id == accountId)) {
      _activeAccountId = accountId;
      final index = _savedAccounts.indexWhere((a) => a.id == accountId);
      if (index != -1) {
        _savedAccounts[index] = _savedAccounts[index].copyWith(
          lastActive: DateTime.now(),
        );
      }
      notifyListeners();
    }
  }

  void addOrUpdateAccount(AccountSession account) {
    final index = _savedAccounts.indexWhere(
      (a) =>
          a.id == account.id ||
          (a.email.toLowerCase() == account.email.toLowerCase() &&
              a.role == account.role &&
              a.organizationName.toLowerCase() ==
                  account.organizationName.toLowerCase()),
    );

    if (index != -1) {
      _savedAccounts[index] = account.copyWith(lastActive: DateTime.now());
      _activeAccountId = _savedAccounts[index].id;
    } else {
      _savedAccounts.insert(0, account);
      _activeAccountId = account.id;
    }
    notifyListeners();
  }

  void removeAccount(String accountId) {
    if (_savedAccounts.length <= 1) return;

    _savedAccounts.removeWhere((a) => a.id == accountId);
    if (_activeAccountId == accountId) {
      _activeAccountId = _savedAccounts.first.id;
    }
    notifyListeners();
  }
}
