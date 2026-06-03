import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/app_colors.dart';
import '../providers/app_provider.dart';
import '../widgets/reward_card.dart';

class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();

    if (!app.isAuthenticated) {
      return const Center(
          child: Text('Sign in to redeem rewards and track your progress.'));
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context, app.user?.balance ?? 0),
          const SizedBox(height: 24),
          Text('Available rewards', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text('Choose a reward and claim it instantly when you have enough points.',
              style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 20),
          Expanded(
            child: app.rewards.isEmpty
                ? const Center(child: Text('No reward items available yet.'))
                : GridView.builder(
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 360,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      childAspectRatio: 0.95,
                    ),
                    itemCount: app.rewards.length,
                    itemBuilder: (context, index) {
                      final reward = app.rewards[index];
                      final canAfford = app.user?.balance != null &&
                          app.user!.balance >= reward.cost;
                      return RewardCard(
                        reward: reward,
                        isAffordable: canAfford,
                        onRedeem: reward.redeemed || !canAfford
                            ? null
                            : () async {
                                try {
                                  await app.redeemReward(reward.id);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                          content: Text(
                                              'Redeemed ${reward.title}. New balance: ${app.user?.balance ?? 0} pts')),
                                    );
                                  }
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

  Widget _buildHeader(BuildContext context, int balance) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.primaryContainer,
        borderRadius: BorderRadius.circular(28),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Rewards balance', style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 8),
          Text('$balance pts', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: AppColors.primary)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text('Spend points on gift cards, boosts, and premium vouchers.',
                    style: Theme.of(context).textTheme.bodyMedium),
              ),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: const Text('Top tier', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
