import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/app_strings.dart';
import '../models/task_item.dart';
import '../providers/app_provider.dart';
import '../widgets/app_stat_card.dart';
import 'profile_screen.dart';
import 'referral_screen.dart';
import 'rewards_screen.dart';
import 'tasks_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const List<Widget> _pages = [
    _HomeTab(),
    TasksScreen(),
    RewardsScreen(),
    ReferralScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.appTitle),
        actions: [
          if (app.isAuthenticated)
            IconButton(
              onPressed: () {
                app.logout();
                Navigator.pushReplacementNamed(context, '/login');
              },
              icon: const Icon(Icons.logout),
              tooltip: 'Logout',
            ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.notifications_none),
          ),
        ],
      ),
      body: app.isLoading
          ? const Center(child: CircularProgressIndicator())
          : app.user == null
              ? _buildEmptyState(context)
              : Column(
                  children: [
                    if (app.errorMessage != null)
                      Container(
                        width: double.infinity,
                        color: Colors.red.shade50,
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          app.errorMessage!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    Expanded(child: IndexedStack(index: app.selectedIndex, children: _pages)),
                  ],
                ),
      bottomNavigationBar: app.user == null
          ? null
          : NavigationBar(
              selectedIndex: app.selectedIndex,
              onDestinationSelected: app.updateIndex,
              destinations: const [
                NavigationDestination(
                    icon: Icon(Icons.home_outlined), label: AppStrings.homeTab),
                NavigationDestination(
                    icon: Icon(Icons.task_alt_outlined),
                    label: AppStrings.tasksTab),
                NavigationDestination(
                    icon: Icon(Icons.redeem_outlined),
                    label: AppStrings.rewardsTab),
                NavigationDestination(
                    icon: Icon(Icons.group_outlined),
                    label: AppStrings.referralTab),
                NavigationDestination(
                    icon: Icon(Icons.person_outline),
                    label: AppStrings.profileTab),
              ],
            ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_outline, size: 72, color: Colors.grey),
            const SizedBox(height: 20),
            const Text(
              'Sign in to access your dashboard and reward tasks.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () =>
                  Navigator.pushReplacementNamed(context, '/login'),
              child: const Text('Sign In'),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeTab extends StatelessWidget {
  const _HomeTab();

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final user = app.user!;
    final availableTasks =
        app.tasks.where((task) => task.status != TaskStatus.completed).toList();

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      children: [
        Text('Welcome back, ${user.name}',
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(user.headline, style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: 24),
        Row(
          children: [
            AppStatCard(
                label: AppStrings.totalBalance,
                value: '${user.balance} pts',
                icon: Icons.account_balance_wallet),
            AppStatCard(
                label: AppStrings.referrals,
                value: '${user.referrals}',
                icon: Icons.group),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            AppStatCard(
                label: AppStrings.streak,
                value: '${user.streak} days',
                icon: Icons.local_fire_department),
            AppStatCard(
                label: AppStrings.activeTasks,
                value: '${user.activeTasks}',
                icon: Icons.task),
          ],
        ),
        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Daily growth mission',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                Text('Complete your top tasks for smarter rewards, faster.',
                    style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 22),
                LinearProgressIndicator(value: user.activeTasks / 10),
                const SizedBox(height: 12),
                Text('${user.activeTasks} of 10 tasks set for today',
                    style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Featured tasks',
                style: Theme.of(context).textTheme.titleMedium),
            Text('${availableTasks.length} open',
                style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 220,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: availableTasks.length,
            itemBuilder: (context, index) {
              final task = availableTasks[index];
              return Container(
                width: 280,
                margin: EdgeInsets.only(
                    right: index + 1 == availableTasks.length ? 0 : 16),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: Theme.of(context)
                              .colorScheme
                              .primary
                              .withAlpha((0.12 * 255).round()),
                          child: Icon(task.icon,
                              color: Theme.of(context).colorScheme.primary),
                        ),
                        const SizedBox(height: 18),
                        Text(task.title,
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 8),
                        Text(task.description,
                            style: Theme.of(context).textTheme.bodyMedium),
                        const Spacer(),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('+${task.rewardPoints} pts',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            FilledButton(
                              onPressed: () => context
                                  .read<AppProvider>()
                                  .handleTaskAction(task.id),
                              child: Text(task.opened ? 'Complete' : 'Open'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
