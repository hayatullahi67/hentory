import 'package:flutter/material.dart';
import '../../core/services/notification_service.dart';
import '../../core/theme/app_colors.dart';
import 'notifications_screen.dart';

/// The bell in a dashboard's app bar, with the number of unread notifications.
class NotificationBellButton extends StatefulWidget {
  const NotificationBellButton({super.key});

  @override
  State<NotificationBellButton> createState() => _NotificationBellButtonState();
}

class _NotificationBellButtonState extends State<NotificationBellButton> with WidgetsBindingObserver {
  final NotificationService _service = NotificationService.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _service.refreshUnreadCount();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Coming back to the app: something may have happened meanwhile.
    if (state == AppLifecycleState.resumed) _service.refreshUnreadCount();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _service,
      builder: (context, _) {
        final count = _service.unreadCount;
        return IconButton(
          tooltip: count == 0 ? 'Notifications' : '$count unread notification${count == 1 ? '' : 's'}',
          onPressed: () async {
            await Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()));
            _service.refreshUnreadCount();
          },
          icon: Badge(
            isLabelVisible: count > 0,
            backgroundColor: AppColors.brandRed,
            label: Text(count > 99 ? '99+' : '$count', style: const TextStyle(color: Colors.white, fontSize: 10)),
            child: Icon(count > 0 ? Icons.notifications_rounded : Icons.notifications_outlined),
          ),
        );
      },
    );
  }
}
