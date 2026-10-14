import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/constants/enums.dart';

/// Formats a clock time as e.g. `9:05 AM`.
String formatPassTime(DateTime t) {
  final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final minute = t.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${t.hour < 12 ? 'AM' : 'PM'}';
}

/// Formats a calendar date as `YYYY-MM-DD`.
String formatPassDate(DateTime d) {
  return "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";
}

enum PassWindowState { open, notYetValid, expired }

enum GateCheckResult { admitted, notYetValid, expired, alreadyUsed, invalid }

class VisitorPassModel {
  final String id;
  final String visitorName;
  final String phone; // Optional, empty when not supplied
  final String hostName;
  final String houseAddress;
  final String tokenCode;
  final String validUntil; // Display label for the validity window
  final AccountStatus status; // active = Expected/Active, approved = Checked In, suspended = Revoked/Expired
  final String qrData;
  final String purpose;
  final String createdBy; // Who issued the code
  final String createdByRole; // Resident, Estate Admin
  final DateTime? validFrom; // Code is rejected at the gate before this time
  final DateTime? validTo; // Code is rejected at the gate after this time

  const VisitorPassModel({
    required this.id,
    required this.visitorName,
    required this.phone,
    required this.hostName,
    required this.houseAddress,
    required this.tokenCode,
    required this.validUntil,
    required this.status,
    required this.qrData,
    this.purpose = 'Personal',
    this.createdBy = '',
    this.createdByRole = 'Resident',
    this.validFrom,
    this.validTo,
  });

  /// Name of whoever issued the code, falling back to the host for older passes.
  String get issuer => createdBy.isNotEmpty ? createdBy : hostName;

  PassWindowState windowStateAt(DateTime now) {
    if (validFrom != null && now.isBefore(validFrom!)) {
      return PassWindowState.notYetValid;
    }
    if (validTo != null && now.isAfter(validTo!)) {
      return PassWindowState.expired;
    }
    return PassWindowState.open;
  }

  VisitorPassModel copyWith({
    String? id,
    String? visitorName,
    String? phone,
    String? hostName,
    String? houseAddress,
    String? tokenCode,
    String? validUntil,
    AccountStatus? status,
    String? qrData,
    String? purpose,
    String? createdBy,
    String? createdByRole,
    DateTime? validFrom,
    DateTime? validTo,
  }) {
    return VisitorPassModel(
      id: id ?? this.id,
      visitorName: visitorName ?? this.visitorName,
      phone: phone ?? this.phone,
      hostName: hostName ?? this.hostName,
      houseAddress: houseAddress ?? this.houseAddress,
      tokenCode: tokenCode ?? this.tokenCode,
      validUntil: validUntil ?? this.validUntil,
      status: status ?? this.status,
      qrData: qrData ?? this.qrData,
      purpose: purpose ?? this.purpose,
      createdBy: createdBy ?? this.createdBy,
      createdByRole: createdByRole ?? this.createdByRole,
      validFrom: validFrom ?? this.validFrom,
      validTo: validTo ?? this.validTo,
    );
  }
}

class ResidentModel {
  final String id;
  final String fullName;
  final String email;
  final String phone;
  final String block; // Street the house is on
  final String houseNumber;
  final AccountStatus status; // pending = Review, active = Approved, rejected = Rejected

  const ResidentModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.block,
    required this.houseNumber,
    required this.status,
  });

  ResidentModel copyWith({
    String? id,
    String? fullName,
    String? email,
    String? phone,
    String? block,
    String? houseNumber,
    AccountStatus? status,
  }) {
    return ResidentModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      block: block ?? this.block,
      houseNumber: houseNumber ?? this.houseNumber,
      status: status ?? this.status,
    );
  }
}

/// A house the estate admin has uploaded to a street.
class EstateHouseModel {
  final String id;
  final String street;
  final String houseNumber;

  const EstateHouseModel({
    required this.id,
    required this.street,
    required this.houseNumber,
  });

  String get address => '$street, $houseNumber';
}

class EstateSecurityStaffModel {
  final String id;
  final String name;
  final String phone;
  final String shift;
  final String terminal;
  final String status; // On Duty, Scheduled, Off Duty

  const EstateSecurityStaffModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.shift,
    required this.terminal,
    required this.status,
  });
}

class EstateActivityLogModel {
  final String id;
  final String visitorName;
  final String hostName;
  final String time;
  final String actionType; // Entry, Exit
  final String securityOfficer; // Who handled it at the gate
  final String status; // SUCCESS, DENIED
  final String createdBy; // Who issued the code
  final String houseAddress;
  final String tokenCode;
  final String note; // Reason shown for denied attempts

  const EstateActivityLogModel({
    required this.id,
    required this.visitorName,
    required this.hostName,
    required this.time,
    required this.actionType,
    required this.securityOfficer,
    required this.status,
    this.createdBy = '',
    this.houseAddress = '',
    this.tokenCode = '',
    this.note = '',
  });

  bool get isDenied => status == 'DENIED';
  bool get isExit => actionType == 'Exit';
  bool get isGateEvent => actionType == 'Entry' || actionType == 'Exit';
}

class EstateService extends ChangeNotifier {
  EstateService._internal() {
    _initializeMockData();
  }

  static final EstateService instance = EstateService._internal();

  final List<VisitorPassModel> _passes = [];
  final List<ResidentModel> _residents = [];
  final List<EstateActivityLogModel> _logs = [];
  final List<String> _streets = [];
  final List<EstateHouseModel> _houses = [];
  final List<EstateSecurityStaffModel> _securityStaff = [];

  List<VisitorPassModel> get passes => List.unmodifiable(_passes);
  List<ResidentModel> get residents => List.unmodifiable(_residents);
  List<EstateActivityLogModel> get logs => List.unmodifiable(_logs);
  List<String> get streets => List.unmodifiable(_streets);
  List<EstateHouseModel> get houses => List.unmodifiable(_houses);
  List<EstateSecurityStaffModel> get securityStaff => List.unmodifiable(_securityStaff);

  /// Active residents plus security officers.
  int get userCount =>
      _residents.where((r) => r.status == AccountStatus.active).length + _securityStaff.length;

  int get occupiedHouseCount => _houses.where((h) => residentsOf(h).isNotEmpty).length;

  /// Successful entries recorded at the gate.
  int get entryCount => _logs.where((l) => l.actionType == 'Entry' && !l.isDenied).length;

  List<EstateHouseModel> housesOn(String street) {
    return _houses.where((h) => h.street == street).toList();
  }

  List<ResidentModel> residentsOf(EstateHouseModel house) {
    return _residents
        .where((r) =>
            r.status == AccountStatus.active &&
            r.block == house.street &&
            r.houseNumber == house.houseNumber)
        .toList();
  }

  void _initializeMockData() {
    // 1. Initial Visitor Passes
    _passes.addAll([
      const VisitorPassModel(
        id: '1',
        visitorName: 'Alice Smith',
        phone: '+234 803 999 1111',
        hostName: 'Ola Oladimeji',
        houseAddress: 'Block B, House 24',
        tokenCode: 'VIS492',
        validUntil: 'Today, 6:00 PM',
        status: AccountStatus.active, // Active
        qrData: 'PASSPOINT-VIS492',
        createdBy: 'Ola Oladimeji',
      ),
      const VisitorPassModel(
        id: '2',
        visitorName: 'Bob Jones',
        phone: '+234 802 888 2222',
        hostName: 'Ola Oladimeji',
        houseAddress: 'Block B, House 24',
        tokenCode: 'VIS711',
        validUntil: 'Today, 2:00 PM',
        status: AccountStatus.approved, // Checked In
        qrData: 'PASSPOINT-VIS711',
        createdBy: 'Ola Oladimeji',
      ),
      const VisitorPassModel(
        id: '3',
        visitorName: 'Charlie Brown',
        phone: '+234 812 777 3333',
        hostName: 'Ola Oladimeji',
        houseAddress: 'Block B, House 24',
        tokenCode: 'VIS088',
        validUntil: 'Yesterday, 8:00 PM',
        status: AccountStatus.suspended, // Expired
        qrData: 'PASSPOINT-VIS088',
        createdBy: 'Ola Oladimeji',
      ),
    ]);

    // 2. Initial Residents
    _residents.addAll([
      const ResidentModel(
        id: 'r1',
        fullName: 'Ola Oladimeji',
        email: 'ola@passpoint.com',
        phone: '+234 803 111 2222',
        block: 'Block B',
        houseNumber: 'House 24',
        status: AccountStatus.active,
      ),
      const ResidentModel(
        id: 'r2',
        fullName: 'Tunde Cole',
        email: 'tunde@gmail.com',
        phone: '+234 809 321 4321',
        block: 'Block A',
        houseNumber: 'House 02',
        status: AccountStatus.pending,
      ),
      const ResidentModel(
        id: 'r3',
        fullName: 'Chioma Nwachukwu',
        email: 'chioma@yahoo.com',
        phone: '+234 811 445 5566',
        block: 'Block B',
        houseNumber: 'House 11',
        status: AccountStatus.pending,
      ),
      const ResidentModel(
        id: 'r4',
        fullName: 'Abubakar Garba',
        email: 'garba@hotmail.com',
        phone: '+234 703 667 8899',
        block: 'Block A',
        houseNumber: 'House 15',
        status: AccountStatus.pending,
      ),
    ]);

    // 3. Initial Logs
    _logs.addAll([
      const EstateActivityLogModel(
        id: 'l1',
        visitorName: 'Bob Jones',
        hostName: 'Ola Oladimeji',
        time: '10:32 AM',
        actionType: 'Entry',
        securityOfficer: 'Officer Mike Johnson',
        status: 'SUCCESS',
        createdBy: 'Ola Oladimeji (Resident)',
        houseAddress: 'Block B, House 24',
        tokenCode: 'VIS711',
      ),
      const EstateActivityLogModel(
        id: 'l2',
        visitorName: 'Alice Smith',
        hostName: 'Ola Oladimeji',
        time: '09:15 AM',
        actionType: 'Entry',
        securityOfficer: 'Officer Mike Johnson',
        status: 'SUCCESS',
        createdBy: 'Ola Oladimeji (Resident)',
        houseAddress: 'Block B, House 24',
        tokenCode: 'VIS492',
      ),
    ]);

    // 4. Streets & houses uploaded by the estate admin
    const seededHouses = {
      'Block A': ['House 01', 'House 02', 'House 03', 'House 15'],
      'Block B': ['House 11', 'House 24', 'House 25'],
      'Block C': ['House 12', 'House 14'],
      'Block D': ['House 05', 'House 08'],
    };
    seededHouses.forEach((street, numbers) {
      _streets.add(street);
      for (final number in numbers) {
        _houses.add(EstateHouseModel(
          id: 'h_${_houses.length + 1}',
          street: street,
          houseNumber: number,
        ));
      }
    });

    // 5. Security officers
    _securityStaff.addAll([
      const EstateSecurityStaffModel(
        id: 's1',
        name: 'Mike Ade',
        phone: '+234 803 111 9999',
        shift: 'Morning Shift (06:00 - 14:00)',
        terminal: 'Main Gate (Gate 1)',
        status: 'On Duty',
      ),
      const EstateSecurityStaffModel(
        id: 's2',
        name: 'Tunde Balogun',
        phone: '+234 803 222 8888',
        shift: 'Morning Shift (06:00 - 14:00)',
        terminal: 'Service Gate (Gate 2)',
        status: 'On Duty',
      ),
      const EstateSecurityStaffModel(
        id: 's3',
        name: 'Chinedu Eze',
        phone: '+234 803 333 7777',
        shift: 'Evening Shift (14:00 - 22:00)',
        terminal: 'Main Gate (Gate 1)',
        status: 'Scheduled',
      ),
      const EstateSecurityStaffModel(
        id: 's4',
        name: 'Ibrahim Musa',
        phone: '+234 803 444 6666',
        shift: 'Night Shift (22:00 - 06:00)',
        terminal: 'Main Gate (Gate 1)',
        status: 'Off Duty',
      ),
    ]);
  }

  // --- ACTIONS ---

  void addPass(VisitorPassModel pass) {
    _passes.insert(0, pass);
    notifyListeners();
  }

  /// Creates a visitor code that only works between [validFrom] and [validTo].
  VisitorPassModel issuePass({
    required String visitorName,
    required String phone,
    required String hostName,
    required String houseAddress,
    required String purpose,
    required String createdBy,
    required String createdByRole,
    required DateTime validFrom,
    required DateTime validTo,
  }) {
    final random = Random();
    String token;
    do {
      token = 'VIS${random.nextInt(900) + 100}';
    } while (_passes.any((p) => p.tokenCode == token));

    final pass = VisitorPassModel(
      id: 'pass_${DateTime.now().microsecondsSinceEpoch}',
      visitorName: visitorName,
      phone: phone,
      hostName: hostName,
      houseAddress: houseAddress,
      tokenCode: token,
      validUntil:
          '${formatPassDate(validFrom)} • ${formatPassTime(validFrom)} - ${formatPassTime(validTo)}',
      status: AccountStatus.active,
      qrData: 'PASSPOINT-$token',
      purpose: purpose,
      createdBy: createdBy,
      createdByRole: createdByRole,
      validFrom: validFrom,
      validTo: validTo,
    );
    addPass(pass);
    return pass;
  }

  void addResident(ResidentModel resident) {
    _residents.insert(0, resident);
    notifyListeners();
  }

  void addSecurityStaff(EstateSecurityStaffModel staff) {
    _securityStaff.insert(0, staff);
    notifyListeners();
  }

  /// Returns false when the street already exists.
  bool addStreet(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || _streets.any((s) => s.toLowerCase() == trimmed.toLowerCase())) {
      return false;
    }
    _streets.add(trimmed);
    notifyListeners();
    return true;
  }

  /// Adds houses to a street, creating the street if needed.
  /// Returns how many were added; duplicates are skipped.
  int addHouses(String street, List<String> houseNumbers) {
    final streetName = street.trim();
    if (streetName.isEmpty) return 0;

    final existingStreet = _streets.firstWhere(
      (s) => s.toLowerCase() == streetName.toLowerCase(),
      orElse: () => '',
    );
    final target = existingStreet.isNotEmpty ? existingStreet : streetName;
    if (existingStreet.isEmpty) _streets.add(target);

    int added = 0;
    for (final number in houseNumbers) {
      final trimmed = number.trim();
      final exists = _houses.any((h) =>
          h.street == target && h.houseNumber.toLowerCase() == trimmed.toLowerCase());
      if (trimmed.isEmpty || exists) continue;
      added++;
      _houses.add(EstateHouseModel(
        id: 'h_${DateTime.now().microsecondsSinceEpoch}_$added',
        street: target,
        houseNumber: trimmed,
      ));
    }
    notifyListeners();
    return added;
  }

  void revokePass(String id) {
    final index = _passes.indexWhere((p) => p.id == id);
    if (index != -1) {
      _passes[index] = _passes[index].copyWith(status: AccountStatus.suspended);
      notifyListeners();
    }
  }

  void approveResident(String id) {
    final index = _residents.indexWhere((r) => r.id == id);
    if (index != -1) {
      final approvedResident = _residents[index].copyWith(status: AccountStatus.active);
      _residents[index] = approvedResident;

      // Log this event
      _logs.insert(0, EstateActivityLogModel(
        id: 'l_${DateTime.now().millisecondsSinceEpoch}',
        visitorName: 'System Approved',
        hostName: approvedResident.fullName,
        time: 'Just Now',
        actionType: 'Resident Activated',
        securityOfficer: 'Estate Admin',
        status: 'SUCCESS',
      ));

      notifyListeners();
    }
  }

  void rejectResident(String id) {
    final index = _residents.indexWhere((r) => r.id == id);
    if (index != -1) {
      _residents[index] = _residents[index].copyWith(status: AccountStatus.rejected);
      notifyListeners();
    }
  }

  /// Gate check by typed code. Unknown codes are [GateCheckResult.invalid].
  GateCheckResult admitByCode(String code, {required String officer, DateTime? now}) {
    final index = _passes.indexWhere((p) => p.tokenCode.toUpperCase() == code.trim().toUpperCase());
    if (index == -1) return GateCheckResult.invalid;
    return admitVisitor(_passes[index].id, officer: officer, now: now);
  }

  /// Admits the visitor if the pass is active and inside its time window,
  /// and records who issued the code and which officer handled it.
  GateCheckResult admitVisitor(String passId, {required String officer, DateTime? now}) {
    final index = _passes.indexWhere((p) => p.id == passId);
    if (index == -1) return GateCheckResult.invalid;

    final pass = _passes[index];
    if (pass.status == AccountStatus.approved) return GateCheckResult.alreadyUsed;
    if (pass.status != AccountStatus.active) return GateCheckResult.expired;

    final checkedAt = now ?? DateTime.now();
    final window = pass.windowStateAt(checkedAt);

    if (window == PassWindowState.notYetValid) {
      _logGateEvent(pass, 'Entry', officer, checkedAt,
          denied: true, note: 'Too early, valid from ${formatPassTime(pass.validFrom!)}');
      notifyListeners();
      return GateCheckResult.notYetValid;
    }

    if (window == PassWindowState.expired) {
      _passes[index] = pass.copyWith(status: AccountStatus.suspended);
      _logGateEvent(pass, 'Entry', officer, checkedAt,
          denied: true, note: 'Code expired at ${formatPassTime(pass.validTo!)}');
      notifyListeners();
      return GateCheckResult.expired;
    }

    _passes[index] = pass.copyWith(status: AccountStatus.approved);
    _logGateEvent(pass, 'Entry', officer, checkedAt);
    notifyListeners();
    return GateCheckResult.admitted;
  }

  void checkOutVisitor(String id, {String officer = 'Officer Mike Johnson'}) {
    final index = _passes.indexWhere((p) => p.id == id);
    if (index != -1) {
      final pass = _passes[index];
      _passes[index] = pass.copyWith(status: AccountStatus.suspended);
      _logGateEvent(pass, 'Exit', officer, DateTime.now());
      notifyListeners();
    }
  }

  void _logGateEvent(
    VisitorPassModel pass,
    String actionType,
    String officer,
    DateTime at, {
    bool denied = false,
    String note = '',
  }) {
    _logs.insert(0, EstateActivityLogModel(
      id: 'l_${at.microsecondsSinceEpoch}',
      visitorName: pass.visitorName,
      hostName: pass.hostName,
      time: formatPassTime(at),
      actionType: actionType,
      securityOfficer: officer,
      status: denied ? 'DENIED' : 'SUCCESS',
      createdBy: '${pass.issuer} (${pass.createdByRole})',
      houseAddress: pass.houseAddress,
      tokenCode: pass.tokenCode,
      note: note,
    ));
  }
}
