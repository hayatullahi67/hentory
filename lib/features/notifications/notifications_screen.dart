import 'package:flutter/material.dart';
import '../../core/services/notification_service.dart';
import '../../core/theme/app_colors.dart';
import '../auth/auth_flow.dart';

/// The signed-in user's notifications, newest first.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final NotificationService _service = NotificationService.instance;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    setState(() => _error = null);
    try {
      await _service.loadFirstPage();
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  Future<void> _loadMore() async {
    try {
      await _service.loadMore();
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    }
  }

  Future<void> _markAllRead() async {
    try {
      await _service.markAllRead();
    } catch (error) {
      if (mounted) showErrorSnack(context, error);
    }
  }

  Future<void> _open(AppNotification notification) async {
    try {
      await _service.markRead(notification);
    } catch (_) {
      // Reading it is what matters; the mark can wait for next time.
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _service,
      builder: (context, _) {
        final items = _service.items;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Notifications'),
            actions: [
              if (_service.unreadCount > 0)
                TextButton(
                  onPressed: _markAllRead,
                  child: const Text('Mark all read', style: TextStyle(color: AppColors.brandRed, fontWeight: FontWeight.bold)),
                ),
            ],
          ),
          body: RefreshIndicator(
            color: AppColors.brandRed,
            onRefresh: _reload,
            child: _buildBody(items),
          ),
        );
      },
    );
  }

  Widget _buildBody(List<AppNotification> items) {
    if (items.isEmpty && _service.isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.brandRed));
    }
    if (items.isEmpty) {
      final error = _error;
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 120),
          Icon(
            error == null ? Icons.notifications_none_rounded : Icons.cloud_off_rounded,
            size: 56,
            color: AppColors.textSecondary,
          ),
          const SizedBox(height: 14),
          Text(
            error == null ? 'No notifications yet' : 'Could not load your notifications',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            error == null
                ? 'Visitors at the gate, approvals and alerts will appear here.'
                : 'Pull down to try again.',
            style: const TextStyle(color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
        ],
      );
    }
    return NotificationListener<ScrollNotification>(
      onNotification: (scroll) {
        if (scroll.metrics.pixels > scroll.metrics.maxScrollExtent - 200) _loadMore();
        return false;
      },
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: items.length + (_service.hasMore ? 1 : 0),
        separatorBuilder: (_, _) => const Divider(color: AppColors.border, height: 1, indent: 72),
        itemBuilder: (context, index) {
          if (index >= items.length) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator(color: AppColors.brandRed, strokeWidth: 2)),
            );
          }
          return _NotificationTile(notification: items[index], onTap: () => _open(items[index]));
        },
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;

  const _NotificationTile({required this.notification, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _look(notification.type);
    return InkWell(
      onTap: onTap,
      child: Container(
        color: notification.read ? null : AppColors.brandRed.withValues(alpha: 0.05),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 21),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          notification.title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: notification.read ? FontWeight.w600 : FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (!notification.read)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(color: AppColors.brandRed, shape: BoxShape.circle),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(notification.body, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.35)),
                  const SizedBox(height: 6),
                  Text(
                    [?notification.organizationName, timeAgo(notification.createdAt)].join(' • '),
                    style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static (IconData, Color) _look(String type) {
    if (type.startsWith('visitor.refused') || type.startsWith('pickup.refused') || type.endsWith('rejected')) {
      return (Icons.gpp_bad_rounded, AppColors.error);
    }
    if (type.startsWith('visitor.')) return (Icons.directions_walk_rounded, AppColors.success);
    if (type.startsWith('student.')) return (Icons.child_care_rounded, AppColors.success);
    if (type.endsWith('approved')) return (Icons.verified_rounded, AppColors.success);
    if (type.endsWith('pending')) return (Icons.hourglass_top_rounded, AppColors.pending);
    if (type.startsWith('notice.')) return (Icons.campaign_rounded, AppColors.brandRed);
    if (type.startsWith('event.')) return (Icons.event_rounded, AppColors.brandRed);
    return (Icons.notifications_rounded, AppColors.brandRed);
  }
}

/// "just now", "5 min ago", "3 h ago", "yesterday", or the date.
String timeAgo(DateTime time, {DateTime? now}) {
  final difference = (now ?? DateTime.now()).difference(time);
  if (difference.inMinutes < 1) return 'just now';
  if (difference.inMinutes < 60) return '${difference.inMinutes} min ago';
  if (difference.inHours < 24) return '${difference.inHours} h ago';
  if (difference.inDays == 1) return 'yesterday';
  if (difference.inDays < 7) return '${difference.inDays} days ago';
  return '${time.day}/${time.month}/${time.year}';
}
