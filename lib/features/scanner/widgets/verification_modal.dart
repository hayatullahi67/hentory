import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../models/verification_payload.dart';

class VerificationModal extends StatelessWidget {
  final VerificationPayload payload;
  final VoidCallback onConfirmed;
  final VoidCallback onDenied;

  const VerificationModal({
    super.key,
    required this.payload,
    required this.onConfirmed,
    required this.onDenied,
  });

  static Future<void> show({
    required BuildContext context,
    required VerificationPayload payload,
    required VoidCallback onConfirmed,
    required VoidCallback onDenied,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) {
        return VerificationModal(
          payload: payload,
          onConfirmed: onConfirmed,
          onDenied: onDenied,
        );
      },
    );
  }

  String _getPrimaryActionLabel() {
    switch (payload.type) {
      case ScanPayloadType.visitorEntry:
        return 'Confirm Arrival (Check-In)';
      case ScanPayloadType.visitorExit:
        return 'Confirm Departure (Check-Out)';
      case ScanPayloadType.studentCheckIn:
        return 'Confirm Arrival (Check-In)';
      case ScanPayloadType.studentCheckOut:
        return 'Confirm Departure (Check-Out)';
      case ScanPayloadType.studentPickup:
        return 'Authorize & Release Student';
      case ScanPayloadType.eventGuest:
        return 'Check In Guest';
    }
  }

  String _getHeadlineTitle() {
    switch (payload.type) {
      case ScanPayloadType.visitorEntry:
        return 'Visitor Entry Pass';
      case ScanPayloadType.visitorExit:
        return 'Visitor Exit Pass';
      case ScanPayloadType.studentCheckIn:
        return 'Student Arrival QR';
      case ScanPayloadType.studentCheckOut:
        return 'Student Self-Release';
      case ScanPayloadType.studentPickup:
        return 'Student Pickup Pass';
      case ScanPayloadType.eventGuest:
        return 'Event Invitation Guest';
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final isValid = payload.status == ScanPayloadStatus.valid;

    // Pick visual styling based on status
    Color statusBannerColor;
    Color statusTextColor;
    String statusLabel;
    IconData statusIcon;

    switch (payload.status) {
      case ScanPayloadStatus.valid:
        statusBannerColor = AppColors.success.withValues(alpha: 0.12);
        statusTextColor = AppColors.success;
        statusLabel = 'VALID PASS';
        statusIcon = Icons.check_circle_rounded;
        break;
      case ScanPayloadStatus.expired:
        statusBannerColor = AppColors.error.withValues(alpha: 0.12);
        statusTextColor = AppColors.error;
        statusLabel = 'EXPIRED PASS';
        statusIcon = Icons.error_rounded;
        break;
      case ScanPayloadStatus.alreadyUsed:
        statusBannerColor = AppColors.pending.withValues(alpha: 0.12);
        statusTextColor = AppColors.pending;
        statusLabel = 'ALREADY SCAN-USED';
        statusIcon = Icons.warning_rounded;
        break;
      case ScanPayloadStatus.invalid:
        statusBannerColor = AppColors.error.withValues(alpha: 0.12);
        statusTextColor = AppColors.error;
        statusLabel = 'INVALID PASS';
        statusIcon = Icons.block_rounded;
        break;
    }

    return Padding(
      padding: EdgeInsets.only(bottom: mediaQuery.viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Pull Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Title and Status Card Section
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24.0,
                  vertical: 8.0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Heading Text
                    Text(
                      _getHeadlineTitle(),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),

                    // Status Pill banner
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 16,
                      ),
                      decoration: BoxDecoration(
                        color: statusBannerColor,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: statusTextColor.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(statusIcon, color: statusTextColor, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            statusLabel,
                            style: TextStyle(
                              color: statusTextColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(color: AppColors.border, height: 24),

              // Payload Payload Details
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'HOLDER DETAILS',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textMuted,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Main Holder Info Block
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.border),
                            ),
                            child: const Icon(
                              Icons.badge_outlined,
                              color: AppColors.primaryGold,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  payload.holderName,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  payload.organizationName,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Key Value grid
                    const Text(
                      'METADATA / PERMISSIONS',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textMuted,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 16,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: payload.metaData.entries.map((entry) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.key,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Text(
                                    entry.value,
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                    textAlign: TextAlign.end,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Actions Section
                    if (isValid) ...[
                      AppButton(
                        text: _getPrimaryActionLabel(),
                        onPressed: () {
                          Navigator.pop(context);
                          onConfirmed();
                        },
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () {
                          Navigator.pop(context);
                          onDenied();
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.error,
                          side: const BorderSide(
                            color: AppColors.error,
                            width: 1.2,
                          ),
                          minimumSize: const Size(double.infinity, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Deny Access / Flag Issue',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ] else ...[
                      AppButton(
                        text: 'Close / Go Back',
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
