  import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../models/reward_item.dart';

class RewardCard extends StatefulWidget {
  final RewardItem reward;
  final VoidCallback? onRedeem;
  final bool isAffordable;
  final bool isFeatured;
  final String? redemptionNote;

  const RewardCard({
    super.key,
    required this.reward,
    this.onRedeem,
    this.isAffordable = true,
    this.isFeatured = false,
    this.redemptionNote,
  });

  @override
  State<RewardCard> createState() => _RewardCardState();
}

class _RewardCardState extends State<RewardCard> {
  bool _isHovering = false;

  IconData _iconForReward() {
    final reward = widget.reward;
    switch (reward.id) {
      case 'paypal':
        return Icons.account_balance_wallet;
      case 'amazon':
        return Icons.shopping_bag;
      case 'google_play':
        return Icons.play_circle_fill;
      case 'itunes':
        return Icons.music_note;
      case 'spotify':
        return Icons.music_note;
      case 'netflix':
        return Icons.tv;
      case 'mobile_topup':
        return Icons.phone_android;
      default:
        return Icons.redeem;
    }
  }

  String _assetNameForReward() {
    final reward = widget.reward;
    final base = (reward.id.isNotEmpty ? reward.id : reward.title)
        .toString()
        .toLowerCase()
        .replaceAll(' ', '_')
        .replaceAll('-', '_');
    return 'assets/logos/$base.png';
  }

  String _assetSvgForReward() {
    final reward = widget.reward;
    final base = (reward.id.isNotEmpty ? reward.id : reward.title)
        .toString()
        .toLowerCase()
        .replaceAll(' ', '_')
        .replaceAll('-', '_');
    return 'assets/logos/$base.svg';
  }

  @override
  Widget build(BuildContext context) {
    final reward = widget.reward;
    final isRedeemed = reward.redeemed;
    final isFeatured = widget.isFeatured;
    final isAffordable = widget.isAffordable;
    final actionLabel = isRedeemed
      ? AppStrings.rewardRedeemed
      : widget.onRedeem != null
        ? reward.id == 'mobile_topup'
          ? AppStrings.rewardMobileTopupLabel
          : 'Redeem'
        : AppStrings.rewardLocked;
    final statusColor = isRedeemed
        ? AppColors.success
        : widget.onRedeem != null
            ? AppColors.primary
            : AppColors.warning;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) => setState(() => _isHovering = false),
      cursor: isRedeemed || !isAffordable
          ? SystemMouseCursors.basic
          : SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, _isHovering ? -4 : 0, 0),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(28),
          border: isFeatured
              ? Border.all(color: AppColors.primary.withAlpha(20), width: 1)
              : Border.all(color: AppColors.surfaceVariant, width: 1),
          boxShadow: [
            BoxShadow(
              color: AppColors.cardShadow,
              blurRadius: isFeatured ? 20 : (_isHovering ? 18 : 10),
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(28),
            onTap: isRedeemed || !isAffordable ? null : widget.onRedeem,
            overlayColor: WidgetStateProperty.resolveWith<Color?>((states) {
              if (states.contains(WidgetState.pressed) ||
                  states.contains(WidgetState.hovered)) {
                return AppColors.primary.withAlpha(20);
              }
              return null;
            }),
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: statusColor.withAlpha(30),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: statusColor.withAlpha(80),
                                width: 1,
                              ),
                            ),
                            child: Center(
                              child: FutureBuilder<bool>(
                                future: _assetExists(_assetSvgForReward()),
                                builder: (context, snap) {
                                  if (snap.connectionState == ConnectionState.done &&
                                      snap.data == true) {
                                    return SvgPicture.asset(
                                      _assetSvgForReward(),
                                      width: 28,
                                      height: 28,
                                      colorFilter: ColorFilter.mode(
                                          statusColor, BlendMode.srcIn),
                                    );
                                  }

                                  return Image.asset(
                                    _assetNameForReward(),
                                    width: 28,
                                    height: 28,
                                    fit: BoxFit.contain,
                                    errorBuilder: (context, error, stackTrace) {
                                      return Icon(_iconForReward(),
                                          color: statusColor, size: 28);
                                    },
                                  );
                                },
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  reward.title,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  reward.category,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(color: AppColors.neutral),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Flexible(
                            child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: statusColor.withAlpha(12),
                              borderRadius: BorderRadius.circular(18),
                            ),
                              child: Text(
                                isRedeemed
                                    ? AppStrings.rewardRedeemed
                                    : isAffordable
                                        ? AppStrings.rewardReady
                                        : AppStrings.rewardLocked,
                                style: TextStyle(
                                  color: statusColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                          ),
                          ),
                        ],
                      ),
                      if (isFeatured) ...[
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withAlpha(18),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Text(
                                AppStrings.rewardRecommended,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: AppColors.secondaryContainer,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Text(
                                AppStrings.rewardTopPick,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: AppColors.secondary,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 14),
                      Text(
                        reward.description,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(height: 1.4),
                      ),
                      if (widget.redemptionNote != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          AppStrings.selectedNumberLabel.replaceFirst('%s', widget.redemptionNote ?? ''),
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Flexible(
                            flex: 3,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: AppColors.primaryContainer.withAlpha(30),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.star,
                                      size: 16, color: AppColors.primary),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      '${reward.cost} pts',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall
                                          ?.copyWith(fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            flex: 2,
                            child: FilledButton(
                              onPressed: isRedeemed || !isAffordable
                                  ? null
                                  : widget.onRedeem,
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 44),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 12),
                                backgroundColor: isRedeemed || !isAffordable
                                    ? AppColors.primaryContainer
                                    : AppColors.primary,
                                foregroundColor: isRedeemed || !isAffordable
                                    ? AppColors.neutral
                                    : AppColors.onPrimary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(22),
                                ),
                              ),
                              child: Text(
                                actionLabel,
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<bool> _assetExists(String assetPath) async {
    try {
      await rootBundle.load(assetPath);
      return true;
    } catch (_) {
      return false;
    }
  }
}
