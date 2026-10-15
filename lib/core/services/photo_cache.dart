import 'dart:typed_data';

import '../api/api.dart';

/// Private pictures (profile and student photos) fetched with the sign-in
/// token, kept in memory so each is downloaded once. Emptied at sign-out so
/// the next person on the phone never sees the last one's pictures.
class PhotoCache {
  PhotoCache._();

  static final Map<String, Future<Uint8List>> _photos = {};

  /// Loads a photo once per address. The address changes with the picture.
  static Future<Uint8List> load(String url) =>
      _photos.putIfAbsent(url, () => ApiClient.instance.getBytes(url).catchError((Object error) {
            _photos.remove(url);
            throw error;
          }));

  static void clear() => _photos.clear();
}
