import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../models/reward_item.dart';

class RewardCard extends StatelessWidget {
  final RewardItem reward;
  final VoidCallback? onRedeem;
  final bool isAffordable;

  const RewardCard({
    super.key,
    required this.reward,
    this.onRedeem,
    this.isAffordable = true,
  });

  IconData _iconForReward() {
    switch (reward.id) {
      case 'reward-giftcard':
        return Icons.card_giftcard;
      case 'reward-superboost':
        return Icons.bolt;
      case 'reward-voucher':
        return Icons.local_cafe;
      default:
        return Icons.redeem;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isRedeemed = reward.redeemed;
    final actionLabel = isRedeemed
        ? 'Redeemed'
        : isAffordable
            ? 'Redeem'
            : 'Need ${reward.cost} pts';
    final statusColor = isRedeemed
        ? AppColors.success
        : isAffordable
            ? AppColors.primary
            : AppColors.warning;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: isRedeemed || !isAffordable ? null : onRedeem,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: statusColor.withAlpha((0.14 * 255).round()),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(_iconForReward(), color: statusColor, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(reward.title,
                        style: Theme.of(context).textTheme.titleMedium),
                  ),
                  Chip(
                    label: Text(
                      isRedeemed ? 'Redeemed' : isAffordable ? 'Ready' : 'Locked',
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    backgroundColor: statusColor.withAlpha((0.12 * 255).round()),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(reward.description, style: Theme.of(context).textTheme.bodyMedium),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${reward.cost} pts',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  FilledButton(
                    onPressed: isRedeemed || !isAffordable ? null : onRedeem,
                    child: Text(actionLabel),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
