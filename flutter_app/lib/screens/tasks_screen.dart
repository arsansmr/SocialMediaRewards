import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/task_item.dart';
import '../providers/app_provider.dart';
import '../widgets/task_card.dart';

class TasksScreen extends StatelessWidget {
  const TasksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Daily tasks', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          Text('Finish tasks and stack points toward premium rewards.',
              style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 20),
          Expanded(
            child: app.tasks.isEmpty
                ? const Center(child: Text('No tasks available right now.'))
                : ListView.builder(
                    itemCount: app.tasks.length,
                    itemBuilder: (context, index) {
                      final task = app.tasks[index];
                      return TaskCard(
                        task: task,
                        onAction: task.status == TaskStatus.completed
                            ? null
                            : () async {
                                try {
                                  await app.handleTaskAction(task.id);
                                } catch (error) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(error.toString())),
                                    );
                                  }
                                }
                              },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
