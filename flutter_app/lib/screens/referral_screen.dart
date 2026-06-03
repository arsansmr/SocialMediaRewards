import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../constants/app_colors.dart';
import '../models/referral_offer.dart';
import '../providers/app_provider.dart';
import '../widgets/referral_banner.dart';

class ReferralScreen extends StatelessWidget {
  const ReferralScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final code = app.user?.referralCode;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Invite friends, earn more',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          Text('Use your referral code to grow your network and unlock bonus points.',
              style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 20),
          _buildOverview(context, app.user?.referrals ?? 0),
          const SizedBox(height: 16),
          ReferralBanner(
            code: code ?? 'SMR-XXXXXX',
            bonusPoints: 120,
            onCopy: () {
              if (code != null) {
                Clipboard.setData(ClipboardData(text: code));
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Referral code copied to clipboard')));
              } else {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Sign in to access your referral code')));
              }
            },
          ),
          const SizedBox(height: 20),
          Text('Referral opportunities', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          Expanded(
            child: app.referrals.isEmpty
                ? const Center(
                    child: Text('No referral offers available at the moment.'),
                  )
                : ListView.builder(
                    itemCount: app.referrals.length,
                    itemBuilder: (context, index) {
                      final item = app.referrals[index];
                      return _ReferralItem(offer: item);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverview(BuildContext context, int referrals) {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(24),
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
                Text('Successful referrals', style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 8),
                Text('$referrals', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: AppColors.primary)),
                const SizedBox(height: 12),
                const Text('Each accepted referral earns bonus points to your account.'),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),
        Container(
          width: 92,
          height: 92,
          decoration: BoxDecoration(
            color: AppColors.primaryContainer,
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Center(
            child: Icon(Icons.group_add, size: 38, color: AppColors.primary),
          ),
        ),
      ],
    );
  }
}

class _ReferralItem extends StatelessWidget {
  final ReferralOffer offer;

  const _ReferralItem({required this.offer});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withAlpha((0.12 * 255).round()),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.campaign, color: AppColors.primary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(offer.title,
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                Text('+${offer.rewardPoints} pts',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 12),
            Text(offer.description,
                style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}
