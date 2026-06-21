import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../models/notification_item.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final List<NotificationItem> _notifications = [
    NotificationItem(
      id: '1',
      title: 'Reward ready to redeem',
      message: 'Your points are enough for a PayPal gift card.',
      timestamp: DateTime.now().subtract(const Duration(hours: 2)),
    ),
    NotificationItem(
      id: '2',
      title: 'New task available',
      message: 'Earn 40 points by following us on TikTok.',
      timestamp: DateTime.now().subtract(const Duration(days: 1, hours: 3)),
    ),
    NotificationItem(
      id: '3',
      title: 'Referral bonus received',
      message: 'You earned 500 points from a friend signup.',
      timestamp: DateTime.now().subtract(const Duration(days: 2, hours: 4)),
    ),
  ];

  void _markAsRead(NotificationItem item) {
    setState(() {
      item.read = true;
    });
  }

  void _removeNotification(String id) {
    setState(() {
      _notifications.removeWhere((item) => item.id == id);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.notificationsButtonLabel),
        backgroundColor: AppColors.surface,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Recent updates', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            Expanded(
              child: _notifications.isEmpty
                  ? Center(
                      child: Text(
                        AppStrings.notificationsUnavailable,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    )
                  : ListView.separated(
                      itemCount: _notifications.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final notification = _notifications[index];
                        return Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: notification.read ? AppColors.surfaceVariant : AppColors.surface,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: const [
                              BoxShadow(
                                color: AppColors.cardShadow,
                                blurRadius: 18,
                                offset: Offset(0, 12),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withAlpha((0.12 * 255).round()),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Icon(Icons.notifications, color: AppColors.primary),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(notification.title, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                                    const SizedBox(height: 6),
                                    Text(notification.message, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.neutral)),
                                    const SizedBox(height: 10),
                                    Text(
                                      _formatTimestamp(notification.timestamp),
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.neutral),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                children: [
                                  IconButton(
                                    onPressed: () => _markAsRead(notification),
                                    icon: Icon(
                                      Icons.check_circle,
                                      color: notification.read ? AppColors.success : AppColors.primary,
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () => _removeNotification(notification.id),
                                    icon: const Icon(Icons.delete_outline, color: AppColors.neutral),
                                  ),
                                ],
                              )
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);
    if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    }
    return '${difference.inDays}d ago';
  }
}
