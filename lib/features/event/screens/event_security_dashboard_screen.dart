import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../scanner/screens/qr_scanner_screen.dart';
import '../../scanner/widgets/manual_code_sheet.dart';
import '../models/event_models.dart';
import '../../auth/login_screen.dart';

class EventSecurityDashboardScreen extends StatefulWidget {
  final int initialIndex;

  const EventSecurityDashboardScreen({super.key, this.initialIndex = 0});

  @override
  State<EventSecurityDashboardScreen> createState() =>
      _EventSecurityDashboardScreenState();
}

class _EventSecurityDashboardScreenState
    extends State<EventSecurityDashboardScreen> {
  late int _currentIndex;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _handleManualCodeEntry(BuildContext context) {
    ManualCodeSheet.show(
      context: context,
      onVerify: (code) {
        final success = EventService.instance.checkInGuestManual(code);
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Text('Guest checked in successfully (PIN: $code)!'),
                ],
              ),
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppColors.success,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(
                    Icons.highlight_off_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Text('Invalid or Already Used Code: $code'),
                ],
              ),
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppColors.error,
            ),
          );
        }
      },
    );
  }

  // --- TAB 0: SCANNER TERMINAL ---
  Widget _buildTerminalTab(
    EventService service,
    EventModel activeEvent,
    int checkedIn,
    int expected,
  ) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),

          // Terminal Status Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border, width: 0.9),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        activeEvent.title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: AppColors.success,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Expanded(
                            child: Text(
                              'Gate 1 Terminal Online',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.success,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.brandRed,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Security',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Metric Cards Row (Overflow-proof reusable StatsCards)
          Row(
            children: [
              Expanded(
                child: StatsCard(
                  label: 'Admitted',
                  value: '$checkedIn',
                  valueColor: AppColors.success,
                  trendText: 'Checked In',
                  trendColor: AppColors.success,
                  onTap: () => setState(() => _currentIndex = 1),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatsCard(
                  label: 'Remaining',
                  value: '$expected',
                  trendText: 'Expected',
                  trendColor: AppColors.neutral,
                  onTap: () => setState(() => _currentIndex = 2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatsCard(
                  label: 'Capacity',
                  value: '${activeEvent.totalCapacity}',
                  trendText: 'Max Guests',
                  trendColor: AppColors.primaryGold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),

          // High Visibility Scan Trigger
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'EVENT TICKET / PASS VERIFICATION',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textSecondary,
                    letterSpacing: 0.8,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  icon: const Icon(Icons.qr_code_scanner_rounded, size: 24),
                  label: const Text(
                    'SCAN GUEST QR TICKET',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGold,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 54),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const QrScannerScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  icon: const Icon(Icons.pin_rounded, size: 20),
                  label: const Text(
                    'ENTER PASS CODE (PIN)',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.border, width: 1.2),
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => _handleManualCodeEntry(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // --- TAB 1: CHECKED-IN GUESTS ---
  Widget _buildCheckedInTab(EventService service, EventModel activeEvent) {
    final checkedIn = service.invitations
        .where((i) => i.eventId == activeEvent.id && i.isCheckedIn)
        .toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          Text(
            'ADMITTED GUESTS (${checkedIn.length})',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: AppColors.textSecondary,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: checkedIn.isEmpty
                ? const Center(
                    child: Text(
                      'No guests checked in yet.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  )
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: checkedIn.length,
                    itemBuilder: (context, index) {
                      final guest = checkedIn[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.success,
                            size: 22,
                          ),
                          title: Text(
                            guest.guestName,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            '${guest.tableAssignment} • ${guest.category} (Party of ${guest.guestsAllowed})',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          trailing: Text(
                            guest.checkInTime ?? 'Admitted',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.success,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  // --- TAB 2: EXPECTED GUESTS ---
  Widget _buildExpectedTab(EventService service, EventModel activeEvent) {
    final expected = service.invitations
        .where((i) => i.eventId == activeEvent.id && !i.isCheckedIn)
        .where((i) {
          final q = _searchQuery.toLowerCase();
          return i.guestName.toLowerCase().contains(q) ||
              i.tokenCode.toLowerCase().contains(q);
        })
        .toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          ModernSearchBar(
            controller: _searchController,
            hintText: 'Search expected guest name or code...',
            onChanged: (v) => setState(() => _searchQuery = v),
          ),
          const SizedBox(height: 16),
          Text(
            'EXPECTED GUEST ROSTER (${expected.length})',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: AppColors.textSecondary,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: expected.isEmpty
                ? const Center(
                    child: Text(
                      'No matching expected guests.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  )
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: expected.length,
                    itemBuilder: (context, index) {
                      final guest = expected[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppColors.primaryGold.withValues(
                              alpha: 0.12,
                            ),
                            child: Text(
                              guest.guestName[0],
                              style: const TextStyle(
                                color: AppColors.primaryGold,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          title: Text(
                            guest.guestName,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            '${guest.tableAssignment} • PIN: ${guest.tokenCode}',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          trailing: ElevatedButton(
                            onPressed: () {
                              service.checkInGuestManual(guest.tokenCode);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Admitted ${guest.guestName}!'),
                                  behavior: SnackBarBehavior.floating,
                                  backgroundColor: AppColors.success,
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              minimumSize: const Size(0, 32),
                            ),
                            child: const Text(
                              'Admit',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  // --- TAB 3: GATE LOG STREAM ---
  Widget _buildLogStreamTab(EventService service, EventModel activeEvent) {
    final checkedIn = service.invitations
        .where((i) => i.eventId == activeEvent.id && i.isCheckedIn)
        .toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          const Text(
            'Live Verification Log Stream',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Real-time gate verification events.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: checkedIn.isEmpty
                ? const Center(
                    child: Text(
                      'No gate logs recorded yet.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  )
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: checkedIn.length,
                    itemBuilder: (context, index) {
                      final g = checkedIn[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: const Icon(
                            Icons.verified_user_rounded,
                            color: AppColors.success,
                            size: 20,
                          ),
                          title: Text(
                            'Admitted: ${g.guestName}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13.5,
                            ),
                          ),
                          subtitle: Text(
                            'Terminal 1 • Table: ${g.tableAssignment}',
                            style: const TextStyle(fontSize: 11),
                          ),
                          trailing: Text(
                            g.checkInTime ?? 'Verified',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final eventService = EventService.instance;

    final titles = [
      'Event Gate Terminal',
      'Admitted Guests',
      'Expected Roster',
      'Gate Audit Trail',
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_currentIndex]),
        centerTitle: true,
        actions: [
          const AccountSwitchAppBarButton(),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: AppColors.error),
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: AnimatedBuilder(
          animation: eventService,
          builder: (context, child) {
            final activeEvent = eventService.activeEvent;
            final checkedIn = activeEvent.checkedInCount;
            final expected = activeEvent.totalCapacity - checkedIn;

            return IndexedStack(
              index: _currentIndex,
              children: [
                _buildTerminalTab(
                  eventService,
                  activeEvent,
                  checkedIn,
                  expected,
                ),
                _buildCheckedInTab(eventService, activeEvent),
                _buildExpectedTab(eventService, activeEvent),
                _buildLogStreamTab(eventService, activeEvent),
              ],
            );
          },
        ),
      ),
      bottomNavigationBar: PasspointBottomNavBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          PasspointNavItem(
            icon: Icons.qr_code_scanner_outlined,
            activeIcon: Icons.qr_code_scanner_rounded,
            label: 'Scanner',
          ),
          PasspointNavItem(
            icon: Icons.check_circle_outline_rounded,
            activeIcon: Icons.check_circle_rounded,
            label: 'Admitted',
          ),
          PasspointNavItem(
            icon: Icons.people_outline_rounded,
            activeIcon: Icons.people_rounded,
            label: 'Expected',
          ),
          PasspointNavItem(
            icon: Icons.history_edu_outlined,
            activeIcon: Icons.history_edu_rounded,
            label: 'Audit Log',
          ),
        ],
      ),
    );
  }
}
