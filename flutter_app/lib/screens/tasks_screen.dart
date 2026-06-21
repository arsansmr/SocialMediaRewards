import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../models/task_item.dart';
import '../providers/app_provider.dart';
import '../widgets/section_header.dart';
import '../widgets/task_card.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  String _selectedCategory = 'All';

  List<String> _categories(List<TaskItem> tasks) {
    final categories = <String>{'All'};
    for (final task in tasks) {
      switch (task.platform?.toUpperCase()) {
        case 'INSTAGRAM':
          categories.add('Instagram');
          break;
        case 'YOUTUBE':
          categories.add('YouTube');
          break;
        case 'TIKTOK':
          categories.add('TikTok');
          break;
        default:
          categories.add('Other');
      }
    }
    return categories.toList();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final categories = _categories(app.tasks);
    if (!categories.contains(_selectedCategory)) {
      _selectedCategory = 'All';
    }

    final filteredTasks = app.tasks.where((task) {
      if (_selectedCategory == 'All') return true;
      final platform = task.platform?.toUpperCase();
      switch (_selectedCategory) {
        case 'Instagram':
          return platform == 'INSTAGRAM';
        case 'YouTube':
          return platform == 'YOUTUBE';
        case 'TikTok':
          return platform == 'TIKTOK';
        default:
          return platform != 'INSTAGRAM' &&
              platform != 'YOUTUBE' &&
              platform != 'TIKTOK';
      }
    }).toList();

    final activeTasks = app.tasks
        .where((task) => task.active && task.status != TaskStatus.completed)
        .length;
    final completedTasks =
        app.tasks.where((task) => task.status == TaskStatus.completed).length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: AppStrings.tasksTitle,
            subtitle: AppStrings.tasksSubtitle,
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.primaryContainer,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(AppStrings.tasksTodayLabel,
                  style: Theme.of(context)
                      .textTheme
                      .labelLarge
                      ?.copyWith(color: AppColors.primary)),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.secondary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withAlpha(24),
                  blurRadius: 24,
                  offset: const Offset(0, 16),
                ),
              ],
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppStrings.homeRewardStreak,
                    style: Theme.of(context)
                        .textTheme
                        .bodyLarge
                        ?.copyWith(color: Colors.white70, height: 1.5)),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _TaskMetricChip(
                      label: '$activeTasks active',
                      color: Colors.white,
                    ),
                    _TaskMetricChip(
                      label: '$completedTasks completed',
                      color: Colors.white70,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha((0.16 * 255).round()),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(AppStrings.tasksPriorityTitle,
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(color: Colors.white)),
                      const SizedBox(height: 10),
                      Text(
                        AppStrings.tasksPriorityDescription,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: categories.map((category) {
                final selected = category == _selectedCategory;
                return Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: ChoiceChip(
                    selected: selected,
                    label: Text(category),
                    selectedColor: AppColors.primary,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : AppColors.onSurface,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    ),
                    backgroundColor: AppColors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    onSelected: (_) => setState(() {
                      _selectedCategory = category;
                    }),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 18),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(28),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.cardShadow,
                    blurRadius: 20,
                    offset: Offset(0, 14),
                  ),
                ],
              ),
              child: RefreshIndicator(
                onRefresh: () => context.read<AppProvider>().refreshData(),
                backgroundColor: AppColors.primary,
                color: Colors.white,
                child: filteredTasks.isEmpty
                    ? SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(
                            vertical: 20, horizontal: 16),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  color: AppColors.primaryContainer,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                padding: const EdgeInsets.all(14),
                                child: const Icon(Icons.task_alt_outlined,
                                    size: 72, color: AppColors.primary),
                              ),
                              const SizedBox(height: 16),
                              Text(AppStrings.tasksNoJobsLabel,
                                  style: Theme.of(context).textTheme.bodyLarge,
                                  textAlign: TextAlign.center),
                              const SizedBox(height: 10),
                              Text(AppStrings.tasksNoJobsSubtitle,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                  textAlign: TextAlign.center),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(
                            vertical: 16, horizontal: 16),
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemCount: filteredTasks.length,
                        itemBuilder: (context, index) {
                          final task = filteredTasks[index];
                          return TaskCard(
                            task: task,
                            onAction: task.status == TaskStatus.completed
                                ? null
                                : () async {
                                    try {
                                      await app.handleTaskAction(task.id);
                                    } catch (error) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(content: Text(error.toString())),
                                        );
                                      }
                                    }
                                  },
                          );
                        },
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TaskMetricChip extends StatelessWidget {
  final String label;
  final Color color;

  const _TaskMetricChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha((0.18 * 255).round()),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(label,
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(color: color, fontWeight: FontWeight.w700)),
    );
  }
}

