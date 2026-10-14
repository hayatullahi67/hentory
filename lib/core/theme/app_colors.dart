import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // --- Mockup Dark & Red Canvas ---
  static const Color background = Color(0xFF0C0D11); // Deep Pitch Dark Canvas (#0C0D11)
  static const Color surface = Color(0xFF16171C); // Elevated Card Dark Grey (#16171C)
  static const Color surfaceElevated = Color(0xFF1E1F25); // Input Fill / Dropdown Fill (#1E1F25)
  static const Color surfaceCard = Color(0xFF16171C);

  // --- Vibrant Brand Red ---
  static const Color brandRed = Color(0xFFE51A24); // Vibrant Red CTA & Badges (#E51A24)
  static const Color brandRedDark = Color(0xFF991B1B);
  static const Color brandRedGlow = Color(0xFFEF4444);
  static const Color brandRedPillBorder = Color(0xFFB91C1C); // Pill outline

  // --- Jet Black & Dark Framing ---
  static const Color brandBlack = Color(0xFF08090C);
  static const Color charcoal = Color(0xFF1A1B22);

  // --- Aliases for compatibility ---
  static const Color primary = brandRed;
  static const Color primaryRed = brandRed;
  static const Color primaryGold = brandRed;

  // --- High-Contrast Typography ---
  static const Color textPrimary = Color(0xFFFFFFFF); // Pure Crisp White (#FFFFFF)
  static const Color textSecondary = Color(0xFF8E8E93); // Muted Grey Subtitle (#8E8E93)
  static const Color textMuted = Color(0xFF5A5B63); // Muted metadata (#5A5B63)
  static const Color textWhite = Color(0xFFFFFFFF);

  // --- Borders & Outlines ---
  static const Color border = Color(0xFF262730); // Subtle Dark Card Border (#262730)
  static const Color borderSubtle = Color(0xFF1F2027);

  // --- Semantic Operational Statuses ---
  static const Color success = Color(0xFF22C55E); // Glowing Operational Emerald Green (#22C55E)
  static const Color error = Color(0xFFE51A24); // Alert / Denied Red (#E51A24)
  static const Color pending = Color(0xFFF59E0B); // Amber / Warning (#F59E0B)
  static const Color neutral = Color(0xFF71717A); // Slate Grey
}
