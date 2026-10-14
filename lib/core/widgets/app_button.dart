import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class AppButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isSecondary;
  final IconData? icon;
  final bool fullWidth;
  final double? width;
  final Color? backgroundColor;
  final Color? textColor;
  final double borderRadius;

  const AppButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isLoading = false,
    this.isSecondary = false,
    this.icon,
    this.fullWidth = true,
    this.width,
    this.backgroundColor,
    this.textColor,
    this.borderRadius = 12,
  });

  @override
  Widget build(BuildContext context) {
    final buttonWidth = fullWidth ? double.infinity : width;
    final isEnabled = onPressed != null && !isLoading;
    
    // Determine text and icon color
    Color effectiveTextColor = textColor ?? Colors.white;
    if (!isEnabled) {
      effectiveTextColor = AppColors.textMuted;
    }

    Widget content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null && !isLoading) ...[
          Icon(
            icon, 
            size: 16, 
            color: effectiveTextColor,
          ),
          const SizedBox(width: 6),
        ],
        if (isLoading)
          SizedBox(
            height: 16,
            width: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(effectiveTextColor),
            ),
          )
        else
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: effectiveTextColor,
                letterSpacing: 0.2,
              ),
            ),
          ),
      ],
    );

    Widget button;
    if (isSecondary) {
      // Secondary: Dark container with subtle outline and white text (matching Image 1 "Sign In")
      button = OutlinedButton(
        onPressed: (isLoading || onPressed == null) ? null : onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: backgroundColor ?? const Color(0xFF14151B),
          foregroundColor: effectiveTextColor,
          disabledForegroundColor: AppColors.textMuted,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
          side: BorderSide(
            color: onPressed == null ? AppColors.border : const Color(0xFF2C2D35),
            width: 1.2,
          ),
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
          ),
        ),
        child: content,
      );
    } else {
      // Primary: Solid vibrant red with bold white text (matching Image 1 & 2 "Get Started" & "Sign In")
      button = ElevatedButton(
        onPressed: (isLoading || onPressed == null) ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor ?? AppColors.brandRed,
          foregroundColor: effectiveTextColor,
          disabledBackgroundColor: const Color(0xFF1E2028),
          disabledForegroundColor: AppColors.textMuted,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
          ),
        ),
        child: content,
      );
    }

    return SizedBox(
      width: buttonWidth,
      height: 44,
      child: button,
    );
  }
}
