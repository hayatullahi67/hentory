import 'package:flutter/material.dart';
import '../../../core/constants/enums.dart';

class EventModel {
  final String id;
  final String title;
  final String type; // Wedding, Conference, Concert, Private Party, Corporate Gala
  final String date;
  final String venue;
  final int totalCapacity;
  final int checkedInCount;
  final AccountStatus status;

  const EventModel({
    required this.id,
    required this.title,
    required this.type,
    required this.date,
    required this.venue,
    required this.totalCapacity,
    required this.checkedInCount,
    required this.status,
  });

  EventModel copyWith({
    String? id,
    String? title,
    String? type,
    String? date,
    String? venue,
    int? totalCapacity,
    int? checkedInCount,
    AccountStatus? status,
  }) {
    return EventModel(
      id: id ?? this.id,
      title: title ?? this.title,
      type: type ?? this.type,
      date: date ?? this.date,
      venue: venue ?? this.venue,
      totalCapacity: totalCapacity ?? this.totalCapacity,
      checkedInCount: checkedInCount ?? this.checkedInCount,
      status: status ?? this.status,
    );
  }
}

class EventGuestInvitationModel {
  final String id;
  final String eventId;
  final String guestName;
  final String phone;
  final String email;
  final int guestsAllowed; // Plus-one count
  final String tableAssignment;
  final String category; // VIP, Regular, VVIP, Vendor, Staff
  final String tokenCode;
  final bool isCheckedIn;
  final String? checkInTime;
  final String qrData;

  const EventGuestInvitationModel({
    required this.id,
    required this.eventId,
    required this.guestName,
    required this.phone,
    required this.email,
    required this.guestsAllowed,
    required this.tableAssignment,
    required this.category,
    required this.tokenCode,
    required this.isCheckedIn,
    this.checkInTime,
    required this.qrData,
  });

  EventGuestInvitationModel copyWith({
    String? id,
    String? eventId,
    String? guestName,
    String? phone,
    String? email,
    int? guestsAllowed,
    String? tableAssignment,
    String? category,
    String? tokenCode,
    bool? isCheckedIn,
    String? checkInTime,
    String? qrData,
  }) {
    return EventGuestInvitationModel(
      id: id ?? this.id,
      eventId: eventId ?? this.eventId,
      guestName: guestName ?? this.guestName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      guestsAllowed: guestsAllowed ?? this.guestsAllowed,
      tableAssignment: tableAssignment ?? this.tableAssignment,
      category: category ?? this.category,
      tokenCode: tokenCode ?? this.tokenCode,
      isCheckedIn: isCheckedIn ?? this.isCheckedIn,
      checkInTime: checkInTime ?? this.checkInTime,
      qrData: qrData ?? this.qrData,
    );
  }
}

class EventSecurityStaffModel {
  final String id;
  final String name;
  final String assignedGate;
  final int checkInsCount;
  final AccountStatus status;

  const EventSecurityStaffModel({
    required this.id,
    required this.name,
    required this.assignedGate,
    required this.checkInsCount,
    required this.status,
  });

  EventSecurityStaffModel copyWith({
    String? id,
    String? name,
    String? assignedGate,
    int? checkInsCount,
    AccountStatus? status,
  }) {
    return EventSecurityStaffModel(
      id: id ?? this.id,
      name: name ?? this.name,
      assignedGate: assignedGate ?? this.assignedGate,
      checkInsCount: checkInsCount ?? this.checkInsCount,
      status: status ?? this.status,
    );
  }
}

class EventService extends ChangeNotifier {
  EventService._internal() {
    _initializeMockData();
  }

  static final EventService instance = EventService._internal();

  final List<EventModel> _events = [];
  final List<EventGuestInvitationModel> _invitations = [];
  final List<EventSecurityStaffModel> _securityStaff = [];
  final List<Map<String, String>> _checkInLogs = [];

  List<EventModel> get events => List.unmodifiable(_events);
  List<EventGuestInvitationModel> get invitations => List.unmodifiable(_invitations);
  List<EventSecurityStaffModel> get securityStaff => List.unmodifiable(_securityStaff);
  List<Map<String, String>> get checkInLogs => List.unmodifiable(_checkInLogs);

  String _activeEventId = 'e1';
  String get activeEventId => _activeEventId;
  
  EventModel get activeEvent => _events.firstWhere((e) => e.id == _activeEventId);

  void setActiveEvent(String eventId) {
    if (_events.any((e) => e.id == eventId)) {
      _activeEventId = eventId;
      notifyListeners();
    }
  }

  void _initializeMockData() {
    // 1. Initial Events
    _events.addAll([
      const EventModel(
        id: 'e1',
        title: 'Ola & Chioma Wedding Gala',
        type: 'Wedding',
        date: 'Dec 18, 2026',
        venue: 'Eko Hotels Grand Ballroom',
        totalCapacity: 350,
        checkedInCount: 214,
        status: AccountStatus.active,
      ),
      const EventModel(
        id: 'e2',
        title: 'Passpoint Developers Summit',
        type: 'Conference',
        date: 'Nov 02, 2026',
        venue: 'Lagos Civic Center',
        totalCapacity: 500,
        checkedInCount: 0,
        status: AccountStatus.active,
      ),
    ]);

    // 2. Initial Invitations
    _invitations.addAll([
      const EventGuestInvitationModel(
        id: 'inv1',
        eventId: 'e1',
        guestName: 'Dr. Adeleke Balogun',
        phone: '+234 803 123 4567',
        email: 'adeleke@yahoo.com',
        guestsAllowed: 1,
        tableAssignment: 'VIP Table 4',
        category: 'VIP',
        tokenCode: 'EVT002',
        isCheckedIn: true,
        checkInTime: '08:14 PM',
        qrData: 'PASSPOINT-EVT002',
      ),
      const EventGuestInvitationModel(
        id: 'inv2',
        eventId: 'e1',
        guestName: 'Sarah Jenkins',
        phone: '+234 703 999 8888',
        email: 'sarah@gmail.com',
        guestsAllowed: 0,
        tableAssignment: 'General Seating',
        category: 'Regular',
        tokenCode: 'EVT742',
        isCheckedIn: true,
        checkInTime: '07:45 PM',
        qrData: 'PASSPOINT-EVT742',
      ),
      const EventGuestInvitationModel(
        id: 'inv3',
        eventId: 'e1',
        guestName: 'Chief Emeka Ofor',
        phone: '+234 811 444 5555',
        email: 'ofor@vip-holdings.com',
        guestsAllowed: 3,
        tableAssignment: 'VVIP Table 1',
        category: 'VVIP',
        tokenCode: 'EVT911',
        isCheckedIn: false,
        qrData: 'PASSPOINT-EVT911',
      ),
      const EventGuestInvitationModel(
        id: 'inv4',
        eventId: 'e1',
        guestName: 'Bisi Alabi',
        phone: '+234 902 111 2222',
        email: 'bisi@eventvendors.org',
        guestsAllowed: 2,
        tableAssignment: 'Vendor Zone',
        category: 'Vendor',
        tokenCode: 'EVT511',
        isCheckedIn: false,
        qrData: 'PASSPOINT-EVT511',
      ),
      const EventGuestInvitationModel(
        id: 'inv5',
        eventId: 'e1',
        guestName: 'Uncle Tunde Johnson',
        phone: '+234 809 333 4444',
        email: 'tunde@weddingfamily.com',
        guestsAllowed: 1,
        tableAssignment: 'VIP Table 4',
        category: 'VIP',
        tokenCode: 'EVT202',
        isCheckedIn: false,
        qrData: 'PASSPOINT-EVT202',
      ),
    ]);

    // 3. Security Staff
    _securityStaff.addAll([
      const EventSecurityStaffModel(
        id: 'sec1',
        name: 'Officer Mike Johnson',
        assignedGate: 'Gate A',
        checkInsCount: 154,
        status: AccountStatus.active,
      ),
      const EventSecurityStaffModel(
        id: 'sec2',
        name: 'Officer Sarah Connor',
        assignedGate: 'Gate B',
        checkInsCount: 60,
        status: AccountStatus.active,
      ),
    ]);

    // 4. Initial Gate Logs
    _checkInLogs.addAll([
      {
        'time': '08:14 PM',
        'log': 'Dr. Adeleke Balogun (+1) checked in at Gate A | Table 4 (Verified by Officer Mike Johnson)',
      },
      {
        'time': '07:45 PM',
        'log': 'Sarah Jenkins checked in at Gate B | General Seating (Verified by Officer Sarah Connor)',
      },
    ]);
  }

  // --- ACTIONS ---

  void createEvent(EventModel event) {
    _events.add(event);
    _activeEventId = event.id; // Switch active event immediately
    notifyListeners();
  }

  void createInvitation(EventGuestInvitationModel invitation) {
    _invitations.insert(0, invitation);
    notifyListeners();
  }

  void toggleCheckIn(String id) {
    final index = _invitations.indexWhere((inv) => inv.id == id);
    if (index != -1) {
      final inv = _invitations[index];
      final isCheckingIn = !inv.isCheckedIn;
      final timeStr = isCheckingIn ? _formatCurrentTime() : null;

      _invitations[index] = inv.copyWith(
        isCheckedIn: isCheckingIn,
        checkInTime: timeStr,
      );

      // Update event checked-in count
      final eventIndex = _events.indexWhere((e) => e.id == inv.eventId);
      if (eventIndex != -1) {
        final ev = _events[eventIndex];
        final increment = isCheckingIn ? 1 : -1;
        _events[eventIndex] = ev.copyWith(
          checkedInCount: ev.checkedInCount + increment,
        );
      }

      // Log this entry
      if (isCheckingIn) {
        _checkInLogs.insert(0, {
          'time': timeStr!,
          'log': '${inv.guestName} (+${inv.guestsAllowed}) checked in | ${inv.tableAssignment} (Verified manually)',
        });
      }

      notifyListeners();
    }
  }

  void checkInGuest(String invitationId) {
    final index = _invitations.indexWhere((inv) => inv.id == invitationId);
    if (index != -1 && !_invitations[index].isCheckedIn) {
      final inv = _invitations[index];
      final timeStr = _formatCurrentTime();

      _invitations[index] = inv.copyWith(
        isCheckedIn: true,
        checkInTime: timeStr,
      );

      // Update event checked-in count
      final eventIndex = _events.indexWhere((e) => e.id == inv.eventId);
      if (eventIndex != -1) {
        final ev = _events[eventIndex];
        _events[eventIndex] = ev.copyWith(
          checkedInCount: ev.checkedInCount + 1,
        );
      }

      // Log this entry
      _checkInLogs.insert(0, {
        'time': timeStr,
        'log': '${inv.guestName} (+${inv.guestsAllowed}) checked in | ${inv.tableAssignment} (Verified by Scanner)',
      });

      notifyListeners();
    }
  }

  bool checkInGuestManual(String code) {
    final cleanCode = code.trim().toUpperCase();
    final index = _invitations.indexWhere((inv) => inv.tokenCode == cleanCode && inv.eventId == _activeEventId);
    if (index != -1) {
      if (!_invitations[index].isCheckedIn) {
        checkInGuest(_invitations[index].id);
        return true;
      }
    }
    return false;
  }

  String _formatCurrentTime() {
    final now = DateTime.now();
    final hour = now.hour.toString().padLeft(2, '0');
    final minute = now.minute.toString().padLeft(2, '0');
    return '$hour:$minute PM';
  }
}
