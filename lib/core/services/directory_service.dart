import '../api/api.dart';
import '../models/account_models.dart';

/// The public lists used by the sign-up dropdowns. No sign-in needed; only
/// active organisations appear.
class DirectoryService {
  DirectoryService._();

  static final DirectoryService instance = DirectoryService._();

  final ApiClient _api = ApiClient.instance;

  Future<List<PickItem>> estates({String? search}) async {
    final reply = await _api.get('/api/estates', query: {'search': search}, auth: false);
    return _items(reply['estates'], (estate) {
      final place = [estate['address'], estate['city']].whereType<String>().where((s) => s.isNotEmpty).join(', ');
      return PickItem(id: estate['id'] as int, label: estate['name'] as String, subtitle: place.isEmpty ? null : place);
    });
  }

  Future<List<PickItem>> streets(int estateId) async {
    final reply = await _api.get('/api/estates/$estateId/streets', auth: false);
    return _items(reply['streets'], (street) {
      final count = street['houseCount'] as int? ?? 0;
      return PickItem(id: street['id'] as int, label: street['name'] as String, subtitle: '$count house${count == 1 ? '' : 's'}');
    });
  }

  Future<List<PickItem>> houses(int estateId, int streetId) async {
    final reply = await _api.get('/api/estates/$estateId/streets/$streetId/houses', auth: false);
    return _items(reply['houses'], (house) => PickItem(id: house['id'] as int, label: house['number'] as String));
  }

  Future<List<PickItem>> schools({String? search}) async {
    final reply = await _api.get('/api/schools', query: {'search': search}, auth: false);
    return _items(reply['schools'], (school) {
      final type = school['schoolType'] as String?;
      final location = school['location'] as String?;
      final parts = [if (type != null) _capitalize(type), if (location != null && location.isNotEmpty) location];
      return PickItem(id: school['id'] as int, label: school['name'] as String, subtitle: parts.isEmpty ? null : parts.join(' • '));
    });
  }

  Future<List<PickItem>> classes(int schoolId) async {
    final reply = await _api.get('/api/schools/$schoolId/classes', auth: false);
    return _items(reply['classes'], (schoolClass) => PickItem(id: schoolClass['id'] as int, label: schoolClass['name'] as String));
  }

  Future<List<PickItem>> events({String? search}) async {
    final reply = await _api.get('/api/events', query: {'search': search}, auth: false);
    return _items(reply['events'], (event) {
      final organizer = event['organizer'];
      final startsAt = DateTime.tryParse(event['startsAt'] as String? ?? '')?.toLocal();
      final parts = [
        if (organizer is Map) organizer['name'] as String,
        if (startsAt != null) '${startsAt.day}/${startsAt.month}/${startsAt.year}',
        if (event['venue'] is String) event['venue'] as String,
      ];
      return PickItem(id: event['id'] as int, label: event['title'] as String, subtitle: parts.join(' • '));
    });
  }

  List<PickItem> _items(Object? list, PickItem Function(Map<String, dynamic>) build) {
    if (list is! List) return const [];
    return list.whereType<Map<String, dynamic>>().map(build).toList();
  }

  static String _capitalize(String value) => value.isEmpty ? value : value[0].toUpperCase() + value.substring(1);
}
