import 'dart:typed_data';

import 'package:flutter/material.dart';
import '../../../core/api/api.dart';
import '../../../core/models/account_models.dart';
import '../../../core/theme/app_colors.dart';

/// A round picture of the user: their photo when they have one, otherwise
/// their initials. Photos are private, so they are fetched with the sign-in
/// token and kept in memory for the rest of the session.
class UserAvatar extends StatelessWidget {
  final AppUser user;
  final double radius;

  const UserAvatar({super.key, required this.user, this.radius = 36});

  static final Map<String, Future<Uint8List>> _cache = {};

  /// Loads a photo once per address. The address changes with the picture.
  static Future<Uint8List> _load(String url) =>
      _cache.putIfAbsent(url, () => ApiClient.instance.getBytes(url).catchError((Object error) {
            _cache.remove(url);
            throw error;
          }));

  @override
  Widget build(BuildContext context) {
    final initials = CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.brandRed.withValues(alpha: 0.15),
      child: Text(
        user.initials,
        style: TextStyle(fontSize: radius * 0.6, fontWeight: FontWeight.bold, color: AppColors.brandRed),
      ),
    );
    final url = user.photoUrl;
    if (url == null) return initials;
    return FutureBuilder<Uint8List>(
      future: _load(url),
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes == null) return initials;
        return CircleAvatar(radius: radius, backgroundImage: MemoryImage(bytes));
      },
    );
  }
}
