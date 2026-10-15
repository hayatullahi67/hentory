import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // --- Dark canvas ---
  static const Color background = Color(0xFF0C0D11); // Deep pitch dark canvas
  static const Color surface = Color(0xFF16171C); // Cards
  static const Color surfaceElevated = Color(0xFF1E1F25); // Input and dropdown fill

  // --- Brand red ---
  static const Color brandRed = Color(0xFFE51A24); // Buttons, badges, highlights

  /// The accent used for "active" and "selected" states. The same red as the brand.
  static const Color primaryGold = brandRed;

  // --- Text ---
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF8E8E93); // Subtitles
  static const Color textMuted = Color(0xFF5A5B63); // Hints and metadata

  // --- Borders ---
  static const Color border = Color(0xFF262730);

  // --- Statuses ---
  static const Color success = Color(0xFF22C55E); // Let in, active, present
  static const Color error = Color(0xFFE51A24); // Refused, failed, destructive
  static const Color pending = Color(0xFFF59E0B); // Waiting, late, warnings
  static const Color neutral = Color(0xFF71717A);
}
