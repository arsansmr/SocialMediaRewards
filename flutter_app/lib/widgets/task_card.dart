import 'package:flutter/material.dart';
import '../models/task_item.dart';

class TaskCard extends StatelessWidget {
  final TaskItem task;
  final VoidCallback? onAction;

  const TaskCard({super.key, required this.task, this.onAction});

  @override
  Widget build(BuildContext context) {
    final isCompleted = task.status == TaskStatus.completed;
    final canOpen = task.active && !task.opened && !isCompleted;
    final canComplete = task.active && task.opened && !isCompleted;
    final actionLabel = isCompleted
        ? 'Completed'
        : canOpen
            ? 'Open task'
            : canComplete
                ? 'Complete'
                : 'Unavailable';

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 10),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .primary
                      .withAlpha((0.15 * 255).round()),
                  child: Icon(task.icon,
                      color: Theme.of(context).colorScheme.primary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(task.title,
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                if (isCompleted)
                  Chip(
                    label: const Text('Done'),
                    backgroundColor: Colors.green.shade50,
                    labelStyle: const TextStyle(color: Colors.green),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(task.description,
                style: Theme.of(context).textTheme.bodyMedium),
            if (task.link != null && task.link!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Link: ${task.link}',
                  style: Theme.of(context).textTheme.bodySmall),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Text('+${task.rewardPoints} pts',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const Spacer(),
                FilledButton(
                  onPressed:
                      (task.status == TaskStatus.completed || !task.active)
                          ? null
                          : onAction,
                  child: Text(actionLabel),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}
