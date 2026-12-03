// lib/models/notification_item.dart
class NotificationItem {
  final String title;
  final String subtitle;
  final DateTime time;
  final bool isRead;

  NotificationItem({
    required this.title,
    required this.subtitle,
    required this.time,
    this.isRead = false,
  });
}
