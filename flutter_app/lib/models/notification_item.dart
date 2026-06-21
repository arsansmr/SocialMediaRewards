class NotificationItem {
  final String id;
  final String title;
  final String message;
  final DateTime timestamp;
  bool read;

  NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.timestamp,
    this.read = false,
  });
}
