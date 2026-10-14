enum ScanPayloadType {
  visitorEntry,
  visitorExit,
  studentCheckIn,
  studentCheckOut,
  studentPickup,
  eventGuest,
}

enum ScanPayloadStatus {
  valid,
  expired,
  alreadyUsed,
  invalid,
}

class VerificationPayload {
  final String tokenId;
  final ScanPayloadType type;
  final ScanPayloadStatus status;
  final String holderName;
  final String organizationName;
  final Map<String, String> metaData;
  final DateTime timestamp;

  const VerificationPayload({
    required this.tokenId,
    required this.type,
    required this.status,
    required this.holderName,
    required this.organizationName,
    required this.metaData,
    required this.timestamp,
  });

  // 1) Valid Estate Visitor (Entry)
  factory VerificationPayload.mockEstateVisitorEntry() {
    return VerificationPayload(
      tokenId: 'EST-940',
      type: ScanPayloadType.visitorEntry,
      status: ScanPayloadStatus.valid,
      holderName: 'John Doe',
      organizationName: 'Greenwood Heights Estate',
      metaData: {
        'Host Resident': 'Ola Oladimeji',
        'Destination House': 'Block B, House 24',
        'Visitor Vehicle': 'Toyota Camry (LND-452-AA)',
        'Access Level': 'Single-Entry Pass',
        'Valid Until': '11:59 PM Today',
      },
      timestamp: DateTime.now(),
    );
  }

  // 1b) Valid Estate Visitor (Exit)
  factory VerificationPayload.mockEstateVisitorExit() {
    return VerificationPayload(
      tokenId: 'EST-940-OUT',
      type: ScanPayloadType.visitorExit,
      status: ScanPayloadStatus.valid,
      holderName: 'John Doe',
      organizationName: 'Greenwood Heights Estate',
      metaData: {
        'Host Resident': 'Ola Oladimeji',
        'Destination House': 'Block B, House 24',
        'Check-In Time': '10:32 AM',
        'Duration Inside': '1h 45m',
      },
      timestamp: DateTime.now(),
    );
  }

  // 2) Valid Student Morning Check-In (Arrival)
  factory VerificationPayload.mockStudentCheckIn() {
    return VerificationPayload(
      tokenId: 'STU-182',
      type: ScanPayloadType.studentCheckIn,
      status: ScanPayloadStatus.valid,
      holderName: 'David Oladimeji',
      organizationName: 'Brookside International School',
      metaData: {
        'Student ID': 'BIS-2026-089',
        'Class / Grade': 'Primary 3',
        'Assigned Roster': 'Mr. Michael Johnson',
        'Parent Name': 'Ola Oladimeji',
        'Parent Contact': '+234 803 111 2222',
      },
      timestamp: DateTime.now(),
    );
  }

  // 3) Valid Student After-School Check-Out (Closing Time / Self-Release)
  factory VerificationPayload.mockStudentCheckOut() {
    return VerificationPayload(
      tokenId: 'STU-182-OUT',
      type: ScanPayloadType.studentCheckOut,
      status: ScanPayloadStatus.valid,
      holderName: 'David Oladimeji',
      organizationName: 'Brookside International School',
      metaData: {
        'Student ID': 'BIS-2026-089',
        'Class / Grade': 'Primary 3',
        'Pickup Mode': 'Self Release (Authorized)',
        'Release Authority': 'Parent Approved',
        'Dismissal Time': '3:30 PM',
      },
      timestamp: DateTime.now(),
    );
  }

  // 4) Valid School Pickup Pass (Parent / Authorized Relative Release)
  factory VerificationPayload.mockStudentPickup() {
    return VerificationPayload(
      tokenId: 'PKP-728',
      type: ScanPayloadType.studentPickup,
      status: ScanPayloadStatus.valid,
      holderName: 'David Oladimeji',
      organizationName: 'Brookside International School',
      metaData: {
        'Class / Grade': 'Primary 3',
        'Authorized Collector': 'John Doe',
        'Relationship': 'Uncle',
        'Verification Source': 'Parent App Token',
        'Release Security': 'Gate 1 Check',
      },
      timestamp: DateTime.now(),
    );
  }

  // 5) Valid Event Guest (Check-In)
  factory VerificationPayload.mockEventGuest() {
    return VerificationPayload(
      tokenId: 'EVT-038',
      type: ScanPayloadType.eventGuest,
      status: ScanPayloadStatus.valid,
      holderName: 'John Doe',
      organizationName: 'Oladimeji Wedding Ceremony',
      metaData: {
        'Invitation Type': 'VIP Guest Pass',
        'Seat / Table': 'Table 8',
        'Allowed Count': '+2 Guests',
        'RSVP Status': 'Confirmed',
      },
      timestamp: DateTime.now(),
    );
  }

  // 6) Error: Invalid / Already Used Pass
  factory VerificationPayload.mockAlreadyUsed() {
    return VerificationPayload(
      tokenId: 'USD-901',
      type: ScanPayloadType.visitorEntry,
      status: ScanPayloadStatus.alreadyUsed,
      holderName: 'Expired Session Code',
      organizationName: 'Passpoint Verification Engine',
      metaData: {
        'Reason Code': 'SC-403-USED',
        'Originally Scanned': '09:42 AM Today',
        'Scanned By Security': 'Officer Mike Johnson',
        'Original Holder': 'Sarah Jenkins',
      },
      timestamp: DateTime.now(),
    );
  }

  // 7) Error: Expired Pass
  factory VerificationPayload.mockExpired() {
    return VerificationPayload(
      tokenId: 'EXP-402',
      type: ScanPayloadType.eventGuest,
      status: ScanPayloadStatus.expired,
      holderName: 'Sarah Jenkins',
      organizationName: 'Greenwood Heights Estate',
      metaData: {
        'Reason Code': 'SC-401-EXPIRED',
        'Validity Period': '2026-08-20 to 2026-08-23',
        'Status': 'Inactive Token',
      },
      timestamp: DateTime.now(),
    );
  }
}
