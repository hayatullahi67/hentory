import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../scanner/screens/qr_scanner_screen.dart';
import '../models/event_models.dart';
import '../../super_admin/models/super_admin_models.dart';
import 'create_event_screen.dart';
import '../../auth/login_screen.dart';

class EventOrganizerDashboardScreen extends StatefulWidget {
  final int initialIndex;

  const EventOrganizerDashboardScreen({super.key, this.initialIndex = 0});

  @override
  State<EventOrganizerDashboardScreen> createState() =>
      _EventOrganizerDashboardScreenState();
}

class _EventOrganizerDashboardScreenState
    extends State<EventOrganizerDashboardScreen> {
  late int _currentIndex;

  // Guest List filter state
  final _guestSearchController = TextEditingController();
  String _guestSearchQuery = '';
  String _selectedCategoryFilter = 'All';

  // New Invite form state
  final _inviteFormKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _tableController = TextEditingController(text: 'Table 1');
  String _selectedCategory = 'Regular';
  int _guestsAllowed = 1;
  bool _isCreatingInvite = false;

  final List<String> _categories = ['Regular', 'VIP', 'VVIP', 'Vendor'];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  @override
  void dispose() {
    _guestSearchController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _tableController.dispose();
    super.dispose();
  }

  void _showActivationGatedDialog(BuildContext context, String eventTitle) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: const [
            Icon(Icons.shield_outlined, color: AppColors.pending, size: 24),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Super Admin Activation Required',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'Your Event Organizer account is awaiting review and activation by the Super Admin.\n\nIssuing invitations and admitting attendees for "$eventTitle" remain locked until this event is officially activated in the Super Admin oversight portal.',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.brandRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Understood'),
          ),
        ],
      ),
    );
  }

  Widget _buildPendingActivationBanner({required String entityName}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.pending.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.pending.withValues(alpha: 0.4),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: AppColors.pending,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Event Pending Super Admin Activation',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                    color: AppColors.pending,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$entityName is awaiting activation from the Super Admin. Guest invitations and attendee admissions are gated until activated.',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _createInvitationFromTab(EventModel activeEvent) {
    if (!SuperAdminService.instance.isOrganizationActivated(activeEvent.title)) {
      _showActivationGatedDialog(context, activeEvent.title);
      return;
    }
    if (_inviteFormKey.currentState!.validate()) {
      setState(() => _isCreatingInvite = true);

      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) {
          setState(() => _isCreatingInvite = false);

          final token = 'EVT${Random().nextInt(900) + 100}';
          final newInvite = EventGuestInvitationModel(
            id: 'inv_${DateTime.now().millisecondsSinceEpoch}',
            eventId: activeEvent.id,
            guestName: _nameController.text.trim(),
            phone: _phoneController.text.trim(),
            email: _emailController.text.trim(),
            guestsAllowed: _guestsAllowed,
            tableAssignment: _tableController.text.trim(),
            category: _selectedCategory,
            tokenCode: token,
            isCheckedIn: false,
            qrData: 'PASSPOINT-EVENT-$token',
          );

          EventService.instance.createInvitation(newInvite);
          _nameController.clear();
          _phoneController.clear();
          _emailController.clear();

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Invitation generated for ${newInvite.guestName}! PIN: $token',
              ),
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppColors.success,
            ),
          );

          setState(() => _currentIndex = 1);
        }
      });
    }
  }

  // --- TAB 0: OVERVIEW ---
  Widget _buildOverviewTab(
    EventService service,
    EventModel activeEvent,
    int totalCapacity,
    int checkedIn,
    int remaining,
  ) {
    final invitations = service.invitations
        .where((i) => i.eventId == activeEvent.id)
        .toList();
    final checkedInGuests = invitations.where((i) => i.isCheckedIn).toList();
    final progress = totalCapacity > 0
        ? (checkedIn / totalCapacity).clamp(0.0, 1.0)
        : 0.0;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),

          if (!SuperAdminService.instance.isOrganizationActivated(activeEvent.title))
            _buildPendingActivationBanner(entityName: activeEvent.title),

          // Event Switcher Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border, width: 0.9),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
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
                        const Text(
                          'EVENT LIVE',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.success,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.brandRed,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Organizer',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        activeEvent.title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: DropdownButton<String>(
                        value: activeEvent.id,
                        isDense: true,
                        underline: const SizedBox(),
                        dropdownColor: AppColors.surfaceElevated,
                        icon: const Icon(
                          Icons.arrow_drop_down,
                          color: AppColors.textSecondary,
                        ),
                        items: service.events.map((e) {
                          return DropdownMenuItem(
                            value: e.id,
                            child: Text(
                              e.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                                color: AppColors.textPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: (id) {
                          if (id != null) service.setActiveEvent(id);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_month_rounded,
                      size: 14,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      activeEvent.date,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Icon(
                      Icons.location_on_rounded,
                      size: 14,
                      color: AppColors.brandRed,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        activeEvent.venue,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Check-in Progress Bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: AppColors.background,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.brandRed,
                    ),
                    minHeight: 8,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${(progress * 100).toInt()}% Admitted',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.brandRed,
                      ),
                    ),
                    Text(
                      '$checkedIn of $totalCapacity Capacity',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // 4 Metric Counters (Overflow-proof 2x2 rows of reusable StatsCards)
          Row(
            children: [
              Expanded(
                child: StatsCard(
                  label: 'Total Capacity',
                  value: '$totalCapacity',
                  trendText: 'Invited',
                  onTap: () => setState(() => _currentIndex = 1),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatsCard(
                  label: 'Checked In',
                  value: '$checkedIn',
                  valueColor: AppColors.success,
                  trendText: 'Admitted',
                  trendColor: AppColors.success,
                  onTap: () => setState(() => _currentIndex = 1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: StatsCard(
                  label: 'Remaining',
                  value: '$remaining',
                  trendText: 'Expected',
                  trendColor: AppColors.neutral,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: StatsCard(
                  label: 'Security Team',
                  value: '8',
                  trendText: 'Gates Live',
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Fast Actions
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.person_add_rounded, size: 18),
                  label: const Text(
                    'New Invite',
                    style: TextStyle(fontSize: 12.5),
                  ),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 42),
                  ),
                  onPressed: () => setState(() => _currentIndex = 2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                  label: const Text(
                    'Open Scanner',
                    style: TextStyle(fontSize: 12.5),
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 42),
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
              ),
            ],
          ),
          const SizedBox(height: 28),

          // Real-time Guest Stream (Matching Image 3 Mockup)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'LIVE GUEST CHECK-IN STREAM',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.8,
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _currentIndex = 1),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 0),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'View All',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.brandRed,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (checkedInGuests.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 24),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: const Center(
                child: Text(
                  'No guests checked in yet.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
              ),
            )
          else
            ...checkedInGuests.take(3).map((g) {
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border, width: 0.9),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.only(right: 12),
                      decoration: const BoxDecoration(
                        color: AppColors.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            g.guestName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${g.tableAssignment} • ${g.category} (Plus ${g.guestsAllowed - 1})',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      g.checkInTime ?? 'Admitted',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.success,
                      ),
                    ),
                  ],
                ),
              );
            }),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // --- TAB 1: GUEST LIST ---
  Widget _buildGuestListTab(EventService service, EventModel activeEvent) {
    final invitations = service.invitations
        .where((i) => i.eventId == activeEvent.id)
        .where((i) {
          final q = _guestSearchQuery.toLowerCase();
          final matches =
              i.guestName.toLowerCase().contains(q) ||
              i.tokenCode.toLowerCase().contains(q) ||
              i.tableAssignment.toLowerCase().contains(q);
          if (!matches) {
            return false;
          }

          if (_selectedCategoryFilter == 'VIP' &&
              i.category != 'VIP' &&
              i.category != 'VVIP') {
            return false;
          }
          if (_selectedCategoryFilter == 'Regular' && i.category != 'Regular') {
            return false;
          }
          if (_selectedCategoryFilter == 'Checked In' && !i.isCheckedIn) {
            return false;
          }
          if (_selectedCategoryFilter == 'Pending' && i.isCheckedIn) {
            return false;
          }

          return true;
        })
        .toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          ModernSearchBar(
            controller: _guestSearchController,
            hintText: 'Search guest, table, PIN...',
            onChanged: (v) => setState(() => _guestSearchQuery = v),
            filterChips: const [
              'All',
              'VIP',
              'Regular',
              'Checked In',
              'Pending',
            ],
            selectedFilter: _selectedCategoryFilter,
            onFilterSelected: (c) =>
                setState(() => _selectedCategoryFilter = c),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'SHOWING ${invitations.length} GUESTS',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.8,
                ),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Add Guest', style: TextStyle(fontSize: 12)),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  minimumSize: const Size(0, 32),
                ),
                onPressed: () => setState(() => _currentIndex = 2),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: invitations.isEmpty
                ? const Center(
                    child: Text(
                      'No guests found matching filters.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  )
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: invitations.length,
                    itemBuilder: (context, index) {
                      final guest = invitations[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(14.0),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: guest.isCheckedIn
                                    ? AppColors.success.withValues(alpha: 0.12)
                                    : AppColors.primaryGold.withValues(
                                        alpha: 0.12,
                                      ),
                                child: Icon(
                                  guest.isCheckedIn
                                      ? Icons.check_circle_rounded
                                      : Icons.person_rounded,
                                  color: guest.isCheckedIn
                                      ? AppColors.success
                                      : AppColors.primaryGold,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          guest.guestName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.background,
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: Text(
                                            guest.category,
                                            style: const TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.primaryGold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${guest.tableAssignment} • Party of ${guest.guestsAllowed}',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'PIN: ${guest.tokenCode}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.neutral,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (!guest.isCheckedIn)
                                ElevatedButton(
                                  onPressed: () {
                                    if (!SuperAdminService.instance.isOrganizationActivated(activeEvent.title)) {
                                      _showActivationGatedDialog(context, activeEvent.title);
                                      return;
                                    }
                                    service.checkInGuestManual(guest.tokenCode);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Checked in ${guest.guestName}!',
                                        ),
                                        behavior: SnackBarBehavior.floating,
                                        backgroundColor: AppColors.success,
                                      ),
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    minimumSize: const Size(0, 30),
                                  ),
                                  child: const Text(
                                    'Check In',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                )
                              else
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.success.withValues(
                                      alpha: 0.1,
                                    ),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    'Admitted',
                                    style: TextStyle(
                                      color: AppColors.success,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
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

  // --- TAB 2: CREATE INVITATION ---
  Widget _buildNewInviteTab(EventModel activeEvent) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Form(
        key: _inviteFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),

            if (!SuperAdminService.instance.isOrganizationActivated(activeEvent.title))
              _buildPendingActivationBanner(entityName: activeEvent.title),

            const Text(
              'Issue Guest Invitation',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Generating guest pass for: ${activeEvent.title}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 20),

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
                  AppTextField(
                    labelText: 'Guest Full Name',
                    hintText: 'e.g. Chief Raymond Dokpesi',
                    controller: _nameController,
                    prefixIcon: Icons.person_outline_rounded,
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Enter guest name'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    labelText: 'Phone Number',
                    hintText: '+234 800 000 0000',
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    prefixIcon: Icons.phone_outlined,
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Enter phone number'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    labelText: 'Email Address (Optional)',
                    hintText: 'guest@example.com',
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    prefixIcon: Icons.email_outlined,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedCategory,
                          decoration: const InputDecoration(
                            labelText: 'Category',
                          ),
                          items: _categories
                              .map(
                                (c) =>
                                    DropdownMenuItem(value: c, child: Text(c)),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setState(() => _selectedCategory = v);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AppTextField(
                          labelText: 'Table / Seat',
                          hintText: 'Table 5',
                          controller: _tableController,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Text(
                        'Total Admitted (Plus-Ones):',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline_rounded),
                        onPressed: _guestsAllowed > 1
                            ? () => setState(() => _guestsAllowed--)
                            : null,
                      ),
                      Text(
                        '$_guestsAllowed',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.add_circle_outline_rounded,
                          color: AppColors.primaryGold,
                        ),
                        onPressed: () => setState(() => _guestsAllowed++),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  AppButton(
                    text: 'Generate Invitation Pass',
                    icon: Icons.send_rounded,
                    isLoading: _isCreatingInvite,
                    onPressed: () => _createInvitationFromTab(activeEvent),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  // --- TAB 3: EVENTS & SETTINGS ---
  Widget _buildEventsSettingsTab(EventService service) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Managed Events',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text(
                  'New Event',
                  style: TextStyle(fontSize: 11.5),
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  minimumSize: const Size(0, 32),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CreateEventScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 12),

          ...service.events.map((e) {
            final isCurrent = e.id == service.activeEvent.id;
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: isCurrent ? AppColors.primaryGold : AppColors.border,
                  width: isCurrent ? 1.5 : 0.8,
                ),
              ),
              child: ListTile(
                leading: Icon(
                  Icons.event_rounded,
                  color: isCurrent ? AppColors.primaryGold : AppColors.neutral,
                ),
                title: Text(
                  e.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                subtitle: Text(
                  '${e.date} • ${e.venue}',
                  style: const TextStyle(fontSize: 11.5),
                ),
                trailing: isCurrent
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryGold.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Active',
                          style: TextStyle(
                            color: AppColors.primaryGold,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      )
                    : TextButton(
                        onPressed: () => service.setActiveEvent(e.id),
                        child: const Text(
                          'Select',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
              ),
            );
          }),

          const SizedBox(height: 24),
          AppButton(
            text: 'Sign Out Organizer Portal',
            isSecondary: true,
            icon: Icons.logout_rounded,
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final eventService = EventService.instance;

    final titles = [
      'Event Command Center',
      'Guest Roster',
      'New Invitation',
      'Events & Settings',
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
          animation: Listenable.merge([eventService, SuperAdminService.instance]),
          builder: (context, child) {
            final activeEvent = eventService.activeEvent;
            final totalCapacity = activeEvent.totalCapacity;
            final checkedIn = activeEvent.checkedInCount;
            final remaining = totalCapacity - checkedIn;

            return IndexedStack(
              index: _currentIndex,
              children: [
                _buildOverviewTab(
                  eventService,
                  activeEvent,
                  totalCapacity,
                  checkedIn,
                  remaining,
                ),
                _buildGuestListTab(eventService, activeEvent),
                _buildNewInviteTab(activeEvent),
                _buildEventsSettingsTab(eventService),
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
            icon: Icons.dashboard_outlined,
            activeIcon: Icons.dashboard_rounded,
            label: 'Overview',
          ),
          PasspointNavItem(
            icon: Icons.people_outline_rounded,
            activeIcon: Icons.people_rounded,
            label: 'Guests',
          ),
          PasspointNavItem(
            icon: Icons.add_circle_outline_rounded,
            activeIcon: Icons.add_circle_rounded,
            label: 'New Invite',
          ),
          PasspointNavItem(
            icon: Icons.tune_rounded,
            activeIcon: Icons.settings_rounded,
            label: 'Events/Setup',
          ),
        ],
      ),
    );
  }
}
