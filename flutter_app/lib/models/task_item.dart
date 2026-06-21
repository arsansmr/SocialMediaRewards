import 'package:flutter/material.dart';

enum TaskStatus { available, completed, locked }

class TaskItem {
  final String id;
  final String title;
  final String description;
  final int rewardPoints;
  final IconData icon;
  final String? platform;
  final TaskStatus status;
  final bool active;
  final bool opened;
  final String? link;

  const TaskItem({
    required this.id,
    required this.title,
    required this.description,
    required this.rewardPoints,
    required this.icon,
    this.platform,
    required this.status,
    required this.active,
    required this.opened,
    required this.link,
  });

  TaskItem copyWith({
    TaskStatus? status,
    bool? opened,
    bool? active,
    String? link,
  }) {
    return TaskItem(
      id: id,
      title: title,
      description: description,
      rewardPoints: rewardPoints,
      icon: icon,
      platform: platform,
      status: status ?? this.status,
      active: active ?? this.active,
      opened: opened ?? this.opened,
      link: link ?? this.link,
    );
  }
}
