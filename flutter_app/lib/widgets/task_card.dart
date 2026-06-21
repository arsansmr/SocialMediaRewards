import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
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
                : 'Locked';
    final statusColor = isCompleted ? AppColors.success : AppColors.primary;
    final statusText = isCompleted
        ? 'Completed'
        : canOpen
            ? 'Ready to open'
            : canComplete
                ? 'Ready to complete'
                : 'Locked';

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.surfaceVariant),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 18,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: statusColor.withAlpha((0.16 * 255).round()),
                  child:
                      _buildPlatformLogo(task.platform, statusColor, task.icon),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        statusText,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: statusColor,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    task.platform?.toUpperCase() ?? 'TASK',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(task.description,
                style: Theme.of(context)
                    .textTheme
                    .bodyLarge
                    ?.copyWith(height: 1.5)),
            if (task.link != null && task.link!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                task.link!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.star, size: 16, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Text('+${task.rewardPoints} pts',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w700, color: AppColors.primary)),
                    ],
                  ),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: (task.status == TaskStatus.completed || !task.active)
                      ? null
                      : onAction,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    backgroundColor: isCompleted || !task.active
                        ? AppColors.surfaceVariant
                        : AppColors.primary,
                    foregroundColor: isCompleted || !task.active
                        ? AppColors.neutral
                        : AppColors.onPrimary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20)),
                  ),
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

Widget _buildPlatformLogo(
    String? platform, Color statusColor, IconData fallbackIcon) {
  final logoUrl = _platformLogoUrl(platform);
  if (logoUrl == null) {
    return Icon(fallbackIcon, color: statusColor, size: 26);
  }

  return ClipOval(
    child: Image.network(
      logoUrl,
      width: 32,
      height: 32,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) =>
          Icon(fallbackIcon, color: statusColor, size: 26),
    ),
  );
}

String? _platformLogoUrl(String? platform) {
  switch (platform?.toUpperCase()) {
    case 'TIKTOK':
      return 'https://upload.wikimedia.org/wikipedia/commons/thumb/0/0a/TikTok_logo.png/512px-TikTok_logo.png';
    case 'INSTAGRAM':
      return 'https://upload.wikimedia.org/wikipedia/commons/thumb/a/a5/Instagram_icon.png/512px-Instagram_icon.png';
    case 'YOUTUBE':
      return 'https://upload.wikimedia.org/wikipedia/commons/thumb/b/b8/YouTube_Logo_2017.svg/512px-YouTube_Logo_2017.svg.png';
    case 'FACEBOOK':
      return 'https://upload.wikimedia.org/wikipedia/commons/thumb/1/16/Facebook-icon-1.png/512px-Facebook-icon-1.png';
    default:
      return null;
  }
}

