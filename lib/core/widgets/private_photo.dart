import 'dart:typed_data';

import 'package:flutter/material.dart';
import '../services/photo_cache.dart';
import '../theme/app_colors.dart';

/// A round picture that is private on the backend (a student's photo): it is
/// fetched with the sign-in token and kept for the rest of the session.
/// Shows [initials] while loading or when there is no picture.
class PrivatePhoto extends StatelessWidget {
  final String? url;
  final String initials;
  final double radius;

  const PrivatePhoto({super.key, required this.url, required this.initials, this.radius = 24});

  @override
  Widget build(BuildContext context) {
    final fallback = CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.brandRed.withValues(alpha: 0.15),
      child: Text(initials, style: TextStyle(fontSize: radius * 0.62, fontWeight: FontWeight.bold, color: AppColors.brandRed)),
    );
    final address = url;
    if (address == null) return fallback;
    return FutureBuilder<Uint8List>(
      future: PhotoCache.load(address),
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        return bytes == null ? fallback : CircleAvatar(radius: radius, backgroundImage: MemoryImage(bytes));
      },
    );
  }
}
