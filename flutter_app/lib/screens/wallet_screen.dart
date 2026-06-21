import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/app_colors.dart';
import '../models/history_entry.dart';
import '../providers/app_provider.dart';

class WalletScreen extends StatelessWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final user = app.user;
    final transactions = app.history;
    final totalEarned = transactions
        .where((entry) => entry.amount > 0)
        .fold<int>(0, (sum, entry) => sum + entry.amount);
    final pending = transactions
        .where((entry) => entry.type == 'pending')
        .fold<int>(0, (sum, entry) => sum + entry.amount);

    if (user == null) {
      return const Center(child: Text('Please sign in to view your wallet.'));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Wallet'),
        backgroundColor: AppColors.surface,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Current balance', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withAlpha((0.18 * 255).round()),
                    blurRadius: 18,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${user.balance} pts', style: Theme.of(context).textTheme.displaySmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 14),
                  Text('Total earned: $totalEarned pts', style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.white70)),
                  const SizedBox(height: 4),
                  Text('Pending earnings: $pending pts', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white70)),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text('Transaction history', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 14),
            if (transactions.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Text('No wallet transactions available yet.'),
              )
            else
              Column(
                children: transactions
                    .map((item) => _buildTransactionTile(context, item))
                    .toList(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionTile(BuildContext context, HistoryEntry entry) {
    final isCredit = entry.amount > 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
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
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: isCredit ? AppColors.successContainer : AppColors.warningContainer,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(isCredit ? Icons.arrow_downward : Icons.arrow_upward,
                color: isCredit ? AppColors.success : AppColors.warning),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.reason, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 6),
                Text(entry.timestamp, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.neutral)),
              ],
            ),
          ),
          Text(
            '${isCredit ? '+' : ''}${entry.amount} pts',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: isCredit ? AppColors.success : AppColors.warning,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}
