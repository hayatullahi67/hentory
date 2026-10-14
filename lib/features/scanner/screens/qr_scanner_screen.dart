import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../models/verification_payload.dart';
import '../widgets/verification_modal.dart';
import '../widgets/manual_code_sheet.dart';

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _scanLineController;
  bool _isTorchOn = false;
  bool _showDebugDrawer = false;

  // Mock stats
  int _verifiedToday = 42;
  int _insideCount = 3;

  @override
  void initState() {
    super.initState();
    // Animation controller for the viewfinder scan line
    _scanLineController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _scanLineController.dispose();
    super.dispose();
  }

  void _simulateScan(VerificationPayload payload) {
    VerificationModal.show(
      context: context,
      payload: payload,
      onConfirmed: () {
        setState(() {
          _verifiedToday++;
          if (payload.type == ScanPayloadType.visitorEntry ||
              payload.type == ScanPayloadType.studentCheckIn) {
            _insideCount++;
          } else if (payload.type == ScanPayloadType.visitorExit ||
              payload.type == ScanPayloadType.studentCheckOut ||
              payload.type == ScanPayloadType.studentPickup) {
            if (_insideCount > 0) _insideCount--;
          }
        });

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
                Text(
                  'Verification Confirmed: ${payload.holderName} Checked-In!',
                ),
              ],
            ),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.success,
          ),
        );
      },
      onDenied: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(
                  Icons.warning_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Text('Access Denied: ${payload.holderName} Flagged.'),
              ],
            ),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.error,
          ),
        );
      },
    );
  }

  void _handleManualCodeEntry() {
    ManualCodeSheet.show(
      context: context,
      onVerify: (code) {
        // Find which mock template matches or default to estate visitor entry
        VerificationPayload payload;
        if (code.startsWith('EST')) {
          payload = VerificationPayload.mockEstateVisitorEntry();
        } else if (code.startsWith('STU')) {
          payload = VerificationPayload.mockStudentCheckIn();
        } else if (code.startsWith('PKP')) {
          payload = VerificationPayload.mockStudentPickup();
        } else if (code.startsWith('EVT')) {
          payload = VerificationPayload.mockEventGuest();
        } else if (code.startsWith('USD')) {
          payload = VerificationPayload.mockAlreadyUsed();
        } else if (code.startsWith('EXP')) {
          payload = VerificationPayload.mockExpired();
        } else {
          // Default valid code
          payload = VerificationPayload(
            tokenId: code,
            type: ScanPayloadType.visitorEntry,
            status: ScanPayloadStatus.valid,
            holderName: 'Manual Guest',
            organizationName: 'Passpoint Security Network',
            metaData: {
              'Manual Pass Code': code,
              'Method': 'Guard Keyboard Input',
              'Access': 'Granted',
            },
            timestamp: DateTime.now(),
          );
        }
        _simulateScan(payload);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final viewfinderSize = size.width * 0.64;

    return Scaffold(
      backgroundColor: Colors.black, // Camera viewport background
      body: Stack(
        children: [
          // 1. Unified Top Navigation and Control Bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.only(
                top: 48,
                left: 16,
                right: 16,
                bottom: 16,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.8),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Back / Close
                  IconButton(
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),

                  // Org & Guard info pill
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.verified_user_rounded,
                          color: AppColors.primaryGold,
                          size: 14,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Gate 1 • Officer Mike',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Torch toggle
                  IconButton(
                    icon: Icon(
                      _isTorchOn
                          ? Icons.flash_on_rounded
                          : Icons.flash_off_rounded,
                      color: _isTorchOn ? AppColors.primaryGold : Colors.white,
                      size: 24,
                    ),
                    onPressed: () {
                      setState(() {
                        _isTorchOn = !_isTorchOn;
                      });
                    },
                  ),
                ],
              ),
            ),
          ),

          // 2. Camera Viewfinder overlay
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Animated Frame Box
                Container(
                  width: viewfinderSize,
                  height: viewfinderSize,
                  decoration: BoxDecoration(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Stack(
                    children: [
                      // Viewfinder border indicators (Corners)
                      CustomPaint(
                        size: Size(viewfinderSize, viewfinderSize),
                        painter: ViewfinderCornerPainter(),
                      ),

                      // Animated Laser Scan Line
                      AnimatedBuilder(
                        animation: _scanLineController,
                        builder: (context, child) {
                          final position =
                              _scanLineController.value * (viewfinderSize - 4);
                          return Positioned(
                            top: position,
                            left: 8,
                            right: 8,
                            child: Container(
                              height: 2,
                              decoration: BoxDecoration(
                                color: AppColors.primaryGold,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primaryGold.withValues(
                                      alpha: 0.6,
                                    ),
                                    blurRadius: 4,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Helper Subtext
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Align the QR code within the frame',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 3. Bottom Actions & Quick Stats Panel
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.only(
                top: 20,
                left: 24,
                right: 24,
                bottom: 32,
              ),
              decoration: const BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Action Trigger
                  AppButton(
                    text: 'Enter Code Manually',
                    icon: Icons.keyboard_rounded,
                    onPressed: _handleManualCodeEntry,
                  ),
                  const SizedBox(height: 20),

                  // Stats Panel Row
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Column(
                          children: [
                            const Text(
                              'TODAY VERIFIED',
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$_verifiedToday',
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          width: 1,
                          height: 28,
                          color: AppColors.border,
                        ),
                        Column(
                          children: [
                            const Text(
                              'CURRENTLY INSIDE',
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$_insideCount',
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 4. Debug Scan Simulator Drawer overlay (expandable chip wrap)
          Positioned(
            right: 16,
            bottom: 160,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (_showDebugDrawer)
                  Card(
                    color: AppColors.surface,
                    elevation: 5,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    child: Container(
                      width: 240,
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'SCAN SIMULATOR',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryGold,
                              letterSpacing: 0.5,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const Divider(height: 16),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _buildDebugChip(
                                label: 'Estate Visitor (In)',
                                color: AppColors.success,
                                onTap: () => _simulateScan(
                                  VerificationPayload.mockEstateVisitorEntry(),
                                ),
                              ),
                              _buildDebugChip(
                                label: 'Estate Visitor (Out)',
                                color: AppColors.textSecondary,
                                onTap: () => _simulateScan(
                                  VerificationPayload.mockEstateVisitorExit(),
                                ),
                              ),
                              _buildDebugChip(
                                label: 'Student Check-In',
                                color: AppColors.primaryGold,
                                onTap: () => _simulateScan(
                                  VerificationPayload.mockStudentCheckIn(),
                                ),
                              ),
                              _buildDebugChip(
                                label: 'Student Check-Out',
                                color: AppColors.primaryGold,
                                onTap: () => _simulateScan(
                                  VerificationPayload.mockStudentCheckOut(),
                                ),
                              ),
                              _buildDebugChip(
                                label: 'Student Pickup',
                                color: AppColors.neutral,
                                onTap: () => _simulateScan(
                                  VerificationPayload.mockStudentPickup(),
                                ),
                              ),
                              _buildDebugChip(
                                label: 'Event Guest',
                                color: AppColors.success,
                                onTap: () => _simulateScan(
                                  VerificationPayload.mockEventGuest(),
                                ),
                              ),
                              _buildDebugChip(
                                label: 'Already Used Code',
                                color: AppColors.error,
                                onTap: () => _simulateScan(
                                  VerificationPayload.mockAlreadyUsed(),
                                ),
                              ),
                              _buildDebugChip(
                                label: 'Expired Pass',
                                color: AppColors.error,
                                onTap: () => _simulateScan(
                                  VerificationPayload.mockExpired(),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 8),

                // Floating Action Trigger toggle
                FloatingActionButton.small(
                  backgroundColor: AppColors.primaryGold,
                  foregroundColor: Colors.white,
                  child: Icon(
                    _showDebugDrawer
                        ? Icons.bug_report_rounded
                        : Icons.construction_rounded,
                  ),
                  onPressed: () {
                    setState(() {
                      _showDebugDrawer = !_showDebugDrawer;
                    });
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDebugChip({
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ),
    );
  }
}

/// Draws 4 corner border brackets representing the scanner viewport frame bounds.
class ViewfinderCornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primaryGold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    const length = 24.0;

    // Top-Left Corner
    canvas.drawLine(const Offset(0, 0), const Offset(length, 0), paint);
    canvas.drawLine(const Offset(0, 0), const Offset(0, length), paint);

    // Top-Right Corner
    canvas.drawLine(
      Offset(size.width, 0),
      Offset(size.width - length, 0),
      paint,
    );
    canvas.drawLine(Offset(size.width, 0), Offset(size.width, length), paint);

    // Bottom-Left Corner
    canvas.drawLine(Offset(0, size.height), Offset(length, size.height), paint);
    canvas.drawLine(
      Offset(0, size.height),
      Offset(0, size.height - length),
      paint,
    );

    // Bottom-Right Corner
    canvas.drawLine(
      Offset(size.width, size.height),
      Offset(size.width - length, size.height),
      paint,
    );
    canvas.drawLine(
      Offset(size.width, size.height),
      Offset(size.width, size.height - length),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
