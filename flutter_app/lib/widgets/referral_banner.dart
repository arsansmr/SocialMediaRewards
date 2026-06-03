import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

class ReferralBanner extends StatelessWidget {
  final String code;
  final int bonusPoints;
  final VoidCallback onCopy;

  const ReferralBanner({
    super.key,
    required this.code,
    required this.bonusPoints,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withAlpha((0.18 * 255).round()),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Your referral badge',
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(color: Colors.white.withAlpha((0.9 * 255).round()))),
          const SizedBox(height: 10),
          Text(code,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  )),
          const SizedBox(height: 16),
          Text('Copy your code and share it with friends to earn $bonusPoints bonus points for each valid signup.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white.withAlpha((0.9 * 255).round()))),
          const SizedBox(height: 20),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
            onPressed: onCopy,
            child: const Text('Copy referral code'),
          ),
        ],
      ),
    );
  }
}
