import 'package:flutter/foundation.dart';
import '../api/api.dart';

/// One entry in the user's notification list.
class AppNotification {
  final int id;

  /// What happened, for example `visitor.arrived` or `membership.approved`.
  final String type;
  final String title;
  final String body;
  final String? organizationName;
  final Map<String, dynamic> data;
  final bool read;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.read,
    required this.createdAt,
    this.organizationName,
    this.data = const {},
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final organization = json['organization'];
    final data = json['data'];
    return AppNotification(
      id: json['id'] as int,
      type: json['type'] as String? ?? '',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      organizationName: organization is Map ? organization['name'] as String? : null,
      data: data is Map<String, dynamic> ? data : const {},
      read: json['read'] as bool? ?? false,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '')?.toLocal() ?? DateTime.now(),
    );
  }

  AppNotification markedRead() => AppNotification(
        id: id,
        type: type,
        title: title,
        body: body,
        organizationName: organizationName,
        data: data,
        read: true,
        createdAt: createdAt,
      );
}

/// The signed-in user's notifications and unread count, from the backend.
/// The same list is kept whether or not the push reached the phone.
class NotificationService extends ChangeNotifier {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final ApiClient _api = ApiClient.instance;

  List<AppNotification> _items = const [];
  int _unreadCount = 0;
  int _page = 0;
  bool _hasMore = true;
  bool _loading = false;

  List<AppNotification> get items => List.unmodifiable(_items);
  int get unreadCount => _unreadCount;
  bool get hasMore => _hasMore;
  bool get isLoading => _loading;

  /// Updates the unread badge only. Quiet: a failure leaves the old number.
  Future<void> refreshUnreadCount() async {
    try {
      final reply = await _api.get('/api/notifications/unread-count');
      _setUnread(reply['unreadCount']);
      notifyListeners();
    } catch (_) {
      // Signed out, offline or anything else: the badge simply stays as it was.
    }
  }

  /// Each fresh start begins a new generation; answers to older requests are ignored.
  int _generation = 0;

  /// Loads the newest page again (pull to refresh, or opening the list).
  Future<void> loadFirstPage() async {
    _generation++;
    _page = 0;
    _hasMore = true;
    _items = const [];
    _loading = false;
    await loadMore();
  }

  /// Loads the next page of older notifications.
  Future<void> loadMore() async {
    if (_loading || !_hasMore) return;
    final generation = _generation;
    _loading = true;
    notifyListeners();
    try {
      final reply = await _api.get('/api/notifications', query: {'page': _page + 1});
      if (generation != _generation) return;
      final list = reply['notifications'];
      final next = list is List
          ? list.whereType<Map<String, dynamic>>().map(AppNotification.fromJson).toList()
          : <AppNotification>[];
      _page += 1;
      _items = [..._items, ...next];
      final total = reply['total'] as int? ?? _items.length;
      _hasMore = _items.length < total && next.isNotEmpty;
      _setUnread(reply['unreadCount']);
    } finally {
      if (generation == _generation) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> markRead(AppNotification notification) async {
    if (notification.read) return;
    final reply = await _api.post('/api/notifications/${notification.id}/read');
    _items = [for (final item in _items) item.id == notification.id ? item.markedRead() : item];
    _setUnread(reply['unreadCount']);
    notifyListeners();
  }

  Future<void> markAllRead() async {
    final reply = await _api.post('/api/notifications/read-all');
    _items = [for (final item in _items) item.markedRead()];
    _setUnread(reply['unreadCount'] ?? 0);
    notifyListeners();
  }

  /// Forgets everything (on sign-out).
  void reset() {
    _generation++;
    _loading = false;
    _items = const [];
    _unreadCount = 0;
    _page = 0;
    _hasMore = true;
    notifyListeners();
  }

  void _setUnread(Object? value) {
    if (value is int) _unreadCount = value;
  }
}
