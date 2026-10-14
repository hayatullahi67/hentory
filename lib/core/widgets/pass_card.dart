import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';
import '../constants/enums.dart';
import 'status_badge.dart';
import 'app_button.dart';

class PassCard extends StatelessWidget {
  final String title;
  final String tokenCode;
  final AccountStatus status;
  final Map<String, String> details;
  final VoidCallback? onShare;
  final VoidCallback? onRevoke;

  const PassCard({
    super.key,
    required this.title,
    required this.tokenCode,
    required this.status,
    required this.details,
    this.onShare,
    this.onRevoke,
  });

  void _copyToClipboard(BuildContext context) {
    Clipboard.setData(ClipboardData(text: tokenCode));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Code "$tokenCode" copied to clipboard!'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.textPrimary,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Section: Title & Status
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                StatusBadge.fromStatus(status),
              ],
            ),
            const Divider(color: AppColors.border, height: 24),

            // Middle Section: Responsive QR Code Placeholder
            Center(
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.textPrimary.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                  border: Border.all(color: AppColors.border, width: 1),
                ),
                padding: const EdgeInsets.all(12),
                child: CustomPaint(
                  painter: MockQRPainter(),
                  child: Container(),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Token Code with Copy Button
            Center(
              child: InkWell(
                onTap: () => _copyToClipboard(context),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        tokenCode,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryGold,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.copy_rounded,
                        color: AppColors.textSecondary,
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Details Grid
            if (details.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border, width: 1),
                ),
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 12,
                    childAspectRatio: 2.5,
                  ),
                  itemCount: details.length,
                  itemBuilder: (context, index) {
                    final key = details.keys.elementAt(index);
                    final value = details[key] ?? '';
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          key.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          value,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 18),
            ],

            // Action Buttons
            Row(
              children: [
                if (onShare != null)
                  Expanded(
                    child: AppButton(
                      text: 'Share Pass',
                      icon: Icons.share_rounded,
                      onPressed: onShare!,
                    ),
                  ),
                if (onShare != null && onRevoke != null)
                  const SizedBox(width: 10),
                if (onRevoke != null &&
                    status != AccountStatus.suspended &&
                    status != AccountStatus.blocked)
                  Expanded(
                    child: AppButton(
                      text: 'Revoke',
                      isSecondary: true,
                      onPressed: onRevoke!,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class MockQRPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.textPrimary
      ..style = PaintingStyle.fill;

    const finderSize = 35.0;

    _drawFinderPattern(canvas, const Offset(0, 0), finderSize, paint);
    _drawFinderPattern(
      canvas,
      Offset(size.width - finderSize, 0),
      finderSize,
      paint,
    );
    _drawFinderPattern(
      canvas,
      Offset(0, size.height - finderSize),
      finderSize,
      paint,
    );

    final spacing = size.width / 15.0;
    for (int i = 0; i < 15; i++) {
      for (int j = 0; j < 15; j++) {
        if (i < 5 && j < 5) continue;
        if (i > 9 && j < 5) continue;
        if (i < 5 && j > 9) continue;

        if ((i * 3 + j * 7) % 5 == 0 || (i * j + i) % 4 == 0) {
          canvas.drawRect(
            Rect.fromLTWH(
              i * spacing + 1,
              j * spacing + 1,
              spacing - 2,
              spacing - 2,
            ),
            paint,
          );
        }
      }
    }
  }

  void _drawFinderPattern(
    Canvas canvas,
    Offset offset,
    double size,
    Paint paint,
  ) {
    canvas.drawRect(Rect.fromLTWH(offset.dx, offset.dy, size, size), paint);

    final whitePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    final innerOffset1 = offset + const Offset(5, 5);
    final innerSize1 = size - 10;
    canvas.drawRect(
      Rect.fromLTWH(innerOffset1.dx, innerOffset1.dy, innerSize1, innerSize1),
      whitePaint,
    );

    final innerOffset2 = offset + const Offset(10, 10);
    final innerSize2 = size - 20;
    canvas.drawRect(
      Rect.fromLTWH(innerOffset2.dx, innerOffset2.dy, innerSize2, innerSize2),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
