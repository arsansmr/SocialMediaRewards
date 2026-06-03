import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../widgets/app_stat_card.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final user = app.user;

    if (user == null) {
      return const Center(child: Text('Please sign in to view your profile.'));
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Your profile', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          Text('Your current campaign performance and activity metrics.',
              style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const CircleAvatar(
                        radius: 28,
                        child: Icon(Icons.person, size: 30),
                      ),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user.name,
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 4),
                          Text(user.handle,
                              style: Theme.of(context).textTheme.bodyMedium),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                          child: AppStatCard(
                              label: 'Balance',
                              value: '${user.balance} pts',
                              icon: Icons.account_balance_wallet,
                              color: Colors.deepPurple)),
                      Expanded(
                          child: AppStatCard(
                              label: 'Referrals',
                              value: '${user.referrals}',
                              icon: Icons.group,
                              color: Colors.indigo)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                          child: AppStatCard(
                              label: 'Streak',
                              value: '${user.streak} days',
                              icon: Icons.auto_graph,
                              color: Colors.green)),
                      Expanded(
                          child: AppStatCard(
                              label: 'Active Tasks',
                              value: '${user.activeTasks}',
                              icon: Icons.task,
                              color: Colors.orange)),
                    ],
                  ),
                  if (user.referredBy != null && user.referredBy!.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text('Referred by', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Text(user.referredBy!, style: Theme.of(context).textTheme.bodyLarge),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Referral code', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.grey.shade200),
            ),
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Expanded(
                    child: Text(user.referralCode,
                        style: Theme.of(context).textTheme.titleMedium)),
                FilledButton(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: user.referralCode));
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Referral code copied')));
                  },
                  child: const Text('Copy'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text('Recent activity', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          if (app.history.isEmpty)
            const Text('No history available yet.')
          else ...[
            ...app.history.take(3).map((entry) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  tileColor: Colors.grey.shade100,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: Text(entry.reason,
                      style: Theme.of(context).textTheme.bodyLarge),
                  subtitle: Text('${entry.timestamp} • ${entry.type}'),
                  trailing: Text(
                    '${entry.amount > 0 ? '+' : ''}${entry.amount}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: entry.amount >= 0 ? Colors.green : Colors.red,
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 10),
            Text('Open profile to see full transaction history.',
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}
