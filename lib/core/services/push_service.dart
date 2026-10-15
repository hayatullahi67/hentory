import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../api/api.dart';
import 'notification_service.dart';

/// Push notifications through Firebase.
///
/// - At start-up: connects to Firebase and prepares the Android channel the
///   backend sends to (`passpoint_alerts`).
/// - After sign-in: asks permission to show notifications and tells the
///   backend this phone's address, so pushes reach it.
/// - At sign-out: tells the backend to stop sending to this phone.
///
/// Anything that fails here never stops the app: the in-app notification
/// list works without push.
class PushService {
  PushService._();

  static final PushService instance = PushService._();

  static const _channel = AndroidNotificationChannel(
    'passpoint_alerts',
    'PassPoint alerts',
    description: 'Visitors at the gate, approvals, school and event alerts.',
    importance: Importance.high,
  );

  final ApiClient _api = ApiClient.instance;
  final FlutterLocalNotificationsPlugin _local = FlutterLocalNotificationsPlugin();

  bool _ready = false;
  String? _token;
  bool _openedAppFromNotification = false;

  /// Called when the user taps a notification while the app is running. Set
  /// by the app to open the list.
  VoidCallback? onOpened;

  /// True once, when a tapped notification started the app: the list should
  /// open as soon as the user is signed in (see [continueAfterSignIn]).
  bool takeLaunchTap() {
    final tapped = _openedAppFromNotification;
    _openedAppFromNotification = false;
    return tapped;
  }

  Future<void> init() async {
    // Only Android is set up for now; iPhone needs its own Firebase file.
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await Firebase.initializeApp();

      await _local.initialize(
        settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
        onDidReceiveNotificationResponse: (_) => onOpened?.call(),
      );
      await _local
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(_channel);

      // With the app open, Android shows nothing by itself: show it here.
      FirebaseMessaging.onMessage.listen(_showWhileOpen);
      // Tapped while the app was in the background.
      FirebaseMessaging.onMessageOpenedApp.listen((_) => onOpened?.call());
      FirebaseMessaging.instance.onTokenRefresh.listen((token) {
        _token = token;
        _sendToken();
      });
      _ready = true;

      // Tapped while the app was closed: wait until the sign-in is restored.
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      final launch = await _local.getNotificationAppLaunchDetails();
      _openedAppFromNotification = initial != null || (launch?.didNotificationLaunchApp ?? false);
    } catch (error) {
      debugPrint('Push notifications are off on this phone: $error');
    }
  }

  /// Asks permission (Android 13+) and registers this phone with the backend.
  /// Call after the user is signed in.
  Future<void> registerDevice() async {
    if (!_ready) return;
    try {
      await FirebaseMessaging.instance.requestPermission();
      _token = await FirebaseMessaging.instance.getToken();
      await _sendToken();
    } catch (error) {
      debugPrint('Could not register for push notifications: $error');
    }
  }

  /// Stops pushes to this phone. Call before signing out, while still signed in.
  Future<void> unregisterDevice() async {
    final token = _token;
    if (!_ready || token == null) return;
    try {
      await _api.delete('/api/notifications/devices', body: {'token': token});
    } on ApiException {
      // The backend drops addresses that stop working on its own.
    }
  }

  Future<void> _sendToken() async {
    final token = _token;
    if (token == null || !await _api.hasSession()) return;
    try {
      await _api.post('/api/notifications/devices', body: {'token': token, 'platform': 'android'});
    } on ApiException catch (error) {
      debugPrint('Could not register for push notifications: ${error.message}');
    }
  }

  Future<void> _showWhileOpen(RemoteMessage message) async {
    NotificationService.instance.refreshUnreadCount();
    final notification = message.notification;
    if (notification == null) return;
    await _local.show(
      id: message.hashCode,
      title: notification.title,
      body: notification.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }
}
