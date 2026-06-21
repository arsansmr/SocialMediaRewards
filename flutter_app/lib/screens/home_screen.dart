import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../models/task_item.dart';
import '../providers/app_provider.dart';
import '../widgets/app_stat_card.dart';
import '../widgets/feature_card.dart';
import '../widgets/task_card.dart';
import 'profile_screen.dart';
import 'referral_screen.dart';
import 'rewards_screen.dart';
import 'tasks_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const List<Widget> _pages = [
    _HomeTab(),
    TasksScreen(),
    ReferralScreen(),
    RewardsScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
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
                    Expanded(
                      child: IndexedStack(index: app.selectedIndex, children: _pages),
                    ),
                  ],
                ),
      bottomNavigationBar: app.user == null
          ? null
          : NavigationBar(
              selectedIndex: app.selectedIndex,
              onDestinationSelected: app.updateIndex,
              destinations: const [
                NavigationDestination(icon: Icon(Icons.home_outlined), label: AppStrings.homeTab),
                NavigationDestination(icon: Icon(Icons.task_alt_outlined), label: AppStrings.tasksTab),
                NavigationDestination(icon: Icon(Icons.group_outlined), label: AppStrings.referralTab),
                NavigationDestination(icon: Icon(Icons.redeem_outlined), label: AppStrings.rewardsTab),
                NavigationDestination(icon: Icon(Icons.person_outline), label: AppStrings.profileTab),
              ],
            ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.secondary],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withAlpha(30),
                    blurRadius: 24,
                    offset: const Offset(0, 16),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(18),
              child: const Icon(Icons.lock_outline, size: 72, color: Colors.white),
            ),
            const SizedBox(height: 24),
            Text(
              AppStrings.homeEmptyState,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pushReplacementNamed(context, '/login'),
                child: const Text(AppStrings.signInButton),
              ),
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
    final pendingTasks = app.tasks.where((task) => task.status != TaskStatus.completed).toList();
    final previewTasks = pendingTasks.take(4).toList();

    return RefreshIndicator(
      onRefresh: () => context.read<AppProvider>().refreshData(),
      backgroundColor: AppColors.primary,
      color: Colors.white,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
        children: [
          _buildHomeHeader(context, user),
          const SizedBox(height: 20),
          _buildBalanceCard(context, app, user),
          const SizedBox(height: 20),
          _buildStatsRow(context, user),
          const SizedBox(height: 24),
          _buildDailyTasksSection(context, app, previewTasks),
          const SizedBox(height: 24),
          _buildFeatureCards(context),
        ],
      ),
    );
  }

  Widget _buildBalanceCard(BuildContext context, AppProvider app, dynamic user) {
    final firstName = user.name.split(' ').first;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withAlpha(26),
            blurRadius: 24,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Hi, $firstName 👋', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Text(AppStrings.homeCurrentBalance, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white70)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha((0.16 * 255).round()),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(Icons.account_balance_wallet, color: Colors.white, size: 26),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text('${user.balance} pts', style: Theme.of(context).textTheme.displayMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              )),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
              onPressed: () => app.updateIndex(3),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(AppStrings.redeemNowButton),
                  SizedBox(width: 8),
                  Icon(Icons.arrow_forward, size: 18),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHomeHeader(BuildContext context, dynamic user) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.backgroundGradientStart, AppColors.backgroundGradientEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.surfaceVariant),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 18,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppStrings.homeWelcomeBack.replaceFirst('%s', user.name),
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w900)),
                    const SizedBox(height: 8),
                    Text(user.headline ?? AppStrings.homeMissionSubtitle,
                      style: Theme.of(context)
                        .textTheme
                        .bodyLarge
                        ?.copyWith(color: AppColors.neutral, height: 1.55)),
                  ],
                ),
              ),
              InkWell(
                onTap: () => Navigator.pushNamed(context, '/notifications'),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.secondary],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(Icons.notifications, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonal(
                  onPressed: () => Navigator.pushNamed(context, '/wallet'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.surface,
                    foregroundColor: AppColors.onSurface,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.account_balance_wallet, size: 18, color: AppColors.primary),
                      SizedBox(width: 8),
                      Text(AppStrings.walletLabel),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.tonal(
                  onPressed: () => Navigator.pushNamed(context, '/notifications'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.surface,
                    foregroundColor: AppColors.onSurface,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.notifications, size: 18, color: AppColors.primary),
                      SizedBox(width: 8),
                      Text(AppStrings.alertsLabel),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _buildMiniBadge(context, 'Tasks', '${user.activeTasks}', AppColors.primary),
              _buildMiniBadge(context, 'Referrals', '${user.referrals}', AppColors.secondary),
              _buildMiniBadge(context, 'Streak', '${user.streak}d', AppColors.warning),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniBadge(BuildContext context, String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: color.withAlpha((0.14 * 255).round()),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w800,
                  )),
          const SizedBox(width: 8),
          Text(label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.neutral,
                    fontWeight: FontWeight.w600,
                  )),
        ],
      ),
    );
  }

  Widget _buildStatsRow(BuildContext context, dynamic user) {
    return Row(
      children: [
        Expanded(
          child: AppStatCard(
            label: AppStrings.totalBalance,
            value: '${user.balance} pts',
            icon: Icons.account_balance_wallet,
          ),
        ),
        Expanded(
          child: AppStatCard(
            label: AppStrings.referrals,
            value: '${user.referrals}',
            icon: Icons.group,
            color: AppColors.secondary,
          ),
        ),
        Expanded(
          child: AppStatCard(
            label: AppStrings.streak,
            value: '${user.streak}',
            icon: Icons.local_fire_department,
            color: AppColors.info,
          ),
        ),
      ],
    );
  }

  Widget _buildDailyTasksSection(BuildContext context, AppProvider app, List<TaskItem> previewTasks) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(AppStrings.homeDailyTasksTitle,
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(AppStrings.homeDailyTasksSubtitle,
                      style: Theme.of(context).textTheme.bodyMedium),
                ],
              ),
            ),
            TextButton(
              onPressed: () => app.updateIndex(1),
              child: const Text(AppStrings.viewAllLabel),
            )
          ],
        ),
        const SizedBox(height: 16),
        if (previewTasks.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.cardShadow,
                  blurRadius: 18,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            child: Text(
              AppStrings.homeNoTasksMessage,
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
          )
        else
          ...previewTasks.map((task) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TaskCard(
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
              ),
            );
          }).toList(),
      ],
    );
  }

  Widget _buildFeatureCards(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppStrings.homeFeaturesTitle,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 14),
        const Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            FeatureCard(
              icon: Icons.flash_on,
              title: 'Fast tasks',
              description: 'Complete quick actions for instant point boosts.',
            ),
            FeatureCard(
              icon: Icons.people_alt,
              title: 'Referral rewards',
              description: 'Share your code and earn bonus points together.',
            ),
            FeatureCard(
              icon: Icons.lock_clock,
              title: 'Streak tracking',
              description: 'Stay consistent and unlock extra daily bonuses.',
            ),
          ],
        ),
      ],
    );
  }
}
