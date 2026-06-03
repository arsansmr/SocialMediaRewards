class PlatformTask {
  final String platform;
  final String label;
  final String icon;
  final bool active;
  final String? link;
  final bool opened;
  final bool completed;

  PlatformTask({
    required this.platform,
    required this.label,
    required this.icon,
    required this.active,
    required this.link,
    required this.opened,
    required this.completed,
  });

  factory PlatformTask.fromJson(Map<String, dynamic> json) {
    return PlatformTask(
      platform: json['platform'] as String,
      label: json['label'] as String,
      icon: json['icon'] as String,
      active: json['active'] as bool,
      link: json['link'] as String?,
      opened: json['opened'] as bool,
      completed: json['completed'] as bool,
    );
  }
}
