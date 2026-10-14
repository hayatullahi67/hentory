import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../../core/constants/enums.dart';
import '../models/event_models.dart';

class EventGuestListScreen extends StatefulWidget {
  const EventGuestListScreen({super.key});

  @override
  State<EventGuestListScreen> createState() => _EventGuestListScreenState();
}

class _EventGuestListScreenState extends State<EventGuestListScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showPassCardPreview(BuildContext context, EventGuestInvitationModel guest) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) {
        return SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                PassCard(
                  title: 'Event Guest Ticket',
                  tokenCode: guest.tokenCode,
                  status: guest.isCheckedIn ? AccountStatus.approved : AccountStatus.active,
                  details: {
                    'Guest Name': guest.guestName,
                    'Category': guest.category,
                    'Table Assignment': guest.tableAssignment,
                    'Plus-Ones': '+${guest.guestsAllowed}',
                  },
                  onShare: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Sharing pass code "${guest.tokenCode}" (Mocked)...'),
                        behavior: SnackBarBehavior.floating,
                        backgroundColor: AppColors.primaryGold,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

  void _resendPass(EventGuestInvitationModel guest) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Pass invitation resent to ${guest.guestName} contact details.'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primaryGold,
      ),
    );
  }

  Widget _buildGuestList(List<EventGuestInvitationModel> guests) {
    if (guests.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.search_off_rounded, color: AppColors.textMuted.withValues(alpha: 0.5), size: 48),
              const SizedBox(height: 12),
              const Text(
                'No matching guests found.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
      itemCount: guests.length,
      itemBuilder: (context, index) {
        final guest = guests[index];
        final statusCol = guest.isCheckedIn ? AppColors.success : AppColors.textMuted;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            guest.guestName,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.background,
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Text(
                                  guest.category,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${guest.tableAssignment} • +${guest.guestsAllowed} Guests',
                                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    
                    // Manual toggle switch for check in override
                    Switch(
                      value: guest.isCheckedIn,
                      activeThumbColor: AppColors.success,
                      activeTrackColor: AppColors.success.withValues(alpha: 0.3),
                      onChanged: (val) {
                        EventService.instance.toggleCheckIn(guest.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              val 
                                  ? '${guest.guestName} checked in manually.' 
                                  : 'Check-in revoked for ${guest.guestName}.',
                            ),
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: val ? AppColors.success : AppColors.error,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(color: AppColors.border, height: 1),
                const SizedBox(height: 12),

                // Lower action row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Status Badge Indicator
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(color: statusCol, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          guest.isCheckedIn 
                              ? 'CHECKED IN at ${guest.checkInTime}'
                              : 'NOT CHECKED IN',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: statusCol,
                          ),
                        ),
                      ],
                    ),

                    // Quick Actions
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.qr_code_rounded, color: AppColors.primaryGold, size: 18),
                          onPressed: () => _showPassCardPreview(context, guest),
                          tooltip: 'View QR Ticket',
                        ),
                        IconButton(
                          icon: const Icon(Icons.send_rounded, color: AppColors.textSecondary, size: 18),
                          onPressed: () => _resendPass(guest),
                          tooltip: 'Resend Pass',
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final eventService = EventService.instance;

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text('Guest Roster'),
        ),
        body: SafeArea(
          child: Column(
            children: [
              // Search input box filter
              Padding(
                padding: const EdgeInsets.only(top: 16.0, left: 20.0, right: 20.0, bottom: 8.0),
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) {
                    setState(() {
                      _searchQuery = val.trim().toLowerCase();
                    });
                  },
                  style: const TextStyle(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Search by guest name or pass code...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _searchQuery = '';
                              });
                            },
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),

              // Tabbed lists
              TabBar(
                indicatorColor: AppColors.primaryGold,
                labelColor: AppColors.primaryGold,
                unselectedLabelColor: AppColors.textSecondary,
                labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                tabs: const [
                  Tab(text: 'All'),
                  Tab(text: 'Checked In'),
                  Tab(text: 'Pending'),
                  Tab(text: 'VIPs'),
                ],
              ),

              Expanded(
                child: AnimatedBuilder(
                  animation: eventService,
                  builder: (context, child) {
                    final activeEvent = eventService.activeEvent;
                    
                    // Filter raw list by search query and active event
                    final allFiltered = eventService.invitations.where((inv) {
                      if (inv.eventId != activeEvent.id) return false;
                      final nameMatches = inv.guestName.toLowerCase().contains(_searchQuery);
                      final tokenMatches = inv.tokenCode.toLowerCase().contains(_searchQuery);
                      return nameMatches || tokenMatches;
                    }).toList();

                    // Split categories
                    final checkedInList = allFiltered.where((i) => i.isCheckedIn).toList();
                    final pendingList = allFiltered.where((i) => !i.isCheckedIn).toList();
                    final vipList = allFiltered.where((i) => i.category == 'VIP' || i.category == 'VVIP').toList();

                    return TabBarView(
                      physics: const BouncingScrollPhysics(),
                      children: [
                        _buildGuestList(allFiltered),
                        _buildGuestList(checkedInList),
                        _buildGuestList(pendingList),
                        _buildGuestList(vipList),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
