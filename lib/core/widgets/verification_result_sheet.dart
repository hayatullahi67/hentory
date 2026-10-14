import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../constants/enums.dart';
import 'app_button.dart';

class VerificationResultSheet extends StatelessWidget {
  final VerificationResult result;
  final String title;
  final String subtitle;
  final Map<String, String> details;
  final String? actionButtonText;
  final VoidCallback? onConfirm;

  const VerificationResultSheet({
    super.key,
    required this.result,
    required this.title,
    required this.subtitle,
    required this.details,
    this.actionButtonText,
    this.onConfirm,
  });

  static Future<T?> show<T>({
    required BuildContext context,
    required VerificationResult result,
    required String title,
    required String subtitle,
    required Map<String, String> details,
    String? actionButtonText,
    VoidCallback? onConfirm,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) {
        return VerificationResultSheet(
          result: result,
          title: title,
          subtitle: subtitle,
          details: details,
          actionButtonText: actionButtonText,
          onConfirm: onConfirm,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final isSuccess = result == VerificationResult.success;
    
    Color bannerColor;
    const Color onBannerColor = Colors.white;
    IconData statusIcon;

    switch (result) {
      case VerificationResult.success:
        bannerColor = AppColors.success;
        statusIcon = Icons.check_circle_rounded;
        break;
      case VerificationResult.expired:
      case VerificationResult.alreadyUsed:
        bannerColor = AppColors.pending;
        statusIcon = Icons.warning_rounded;
        break;
      case VerificationResult.invalid:
      case VerificationResult.unauthorized:
        bannerColor = AppColors.error;
        statusIcon = Icons.block_rounded;
        break;
    }

    return Padding(
      padding: EdgeInsets.only(
        bottom: mediaQuery.viewInsets.bottom,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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

              // Banner Indicator
              Container(
                color: bannerColor,
                padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                child: Column(
                  children: [
                    Icon(
                      statusIcon,
                      size: 64,
                      color: onBannerColor,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      result.title.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: onBannerColor,
                        letterSpacing: 1.0,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      result.description,
                      style: TextStyle(
                        fontSize: 13,
                        color: onBannerColor.withValues(alpha: 0.9),
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),

              // Content Details Box
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: 24),

                    if (details.isNotEmpty) ...[
                      const Text(
                        'VERIFICATION DETAILS',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textSecondary,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: details.entries.map((entry) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6.0),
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
                      const SizedBox(height: 28),
                    ],

                    Row(
                      children: [
                        if (isSuccess && onConfirm != null) ...[
                          Expanded(
                            child: AppButton(
                              text: actionButtonText ?? 'Confirm Action',
                              onPressed: () {
                                Navigator.pop(context);
                                onConfirm!();
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: AppButton(
                            text: isSuccess && onConfirm != null ? 'Cancel' : 'Close',
                            isSecondary: isSuccess && onConfirm != null,
                            onPressed: () => Navigator.pop(context),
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
    );
  }
}
