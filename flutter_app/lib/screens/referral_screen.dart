import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../models/referral_offer.dart';
import '../providers/app_provider.dart';
import '../widgets/referral_banner.dart';
import '../widgets/section_header.dart';

class ReferralScreen extends StatelessWidget {
  const ReferralScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    if (app.user == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.group_add, size: 72, color: AppColors.primary),
              const SizedBox(height: 20),
              Text(
                AppStrings.referralSignInPrompt,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.pushReplacementNamed(context, '/login'),
                child: const Text(AppStrings.signInButton),
              ),
            ],
          ),
        ),
      );
    }

    final code = app.user?.referralCode;
    final referralsCount = app.user?.referrals ?? 0;

    void copyReferralText() {
      if (code != null) {
        final invitationText = AppStrings.referralInvitationCopyText.replaceFirst('%s', code);
        Clipboard.setData(ClipboardData(text: invitationText));
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(AppStrings.referralClipboardSuccess)));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(AppStrings.referralSignInPrompt)));
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: AppStrings.referralTitle,
            subtitle: AppStrings.referralSubtitle,
          ),
          const SizedBox(height: 20),
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.secondary, AppColors.primary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withAlpha(46),
                  blurRadius: 24,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            padding: const EdgeInsets.all(18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(AppStrings.referralShareAndEarn,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(color: Colors.white)),
                      const SizedBox(height: 8),
                      Text(AppStrings.referralPreviewSubtitle,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: Colors.white70, height: 1.5)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 16),
                  ),
                  onPressed: code != null ? copyReferralText : null,
                  child: const Text(AppStrings.referralBannerCopyButton),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ReferralBanner(
            code: code ?? 'SMR-XXXXXX',
            bonusPoints: 3,
            onCopy: copyReferralText,
          ),
          const SizedBox(height: 20),
          _buildReferralOverview(context, referralsCount, copyReferralText),
          const SizedBox(height: 20),
          const SectionHeader(
            title: AppStrings.referralSectionTitle,
            subtitle: AppStrings.referralSectionSubtitle,
          ),
          const SizedBox(height: 10),
          if (app.referrals.isEmpty)
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    padding: const EdgeInsets.all(14),
                    child: const Icon(Icons.group_add,
                        size: 64, color: AppColors.primary),
                  ),
                  const SizedBox(height: 14),
                  Text(AppStrings.referralNoOffersTitle,
                      style: Theme.of(context).textTheme.bodyLarge,
                      textAlign: TextAlign.center),
                  const SizedBox(height: 10),
                  Text(
                    AppStrings.referralNoOffersBody,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: AppColors.neutral),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: copyReferralText,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 16),
                    ),
                    child: const Text(AppStrings.referralBannerCopyButton),
                  ),
                ],
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.only(top: 12),
              itemCount: app.referrals.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = app.referrals[index];
                return _ReferralItem(
                  offer: item,
                  referralCode: code,
                  onCopy: copyReferralText,
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildReferralOverview(
      BuildContext context, int referralCount, VoidCallback onTapIcon) {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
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
                Text(AppStrings.referralOverviewLabel,
                    style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 6),
                Text('$referralCount',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppColors.primary, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                Text(AppStrings.referralOverviewBody,
                    style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),
        InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTapIcon,
          child: Container(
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
        ),
      ],
    );
  }
}

class _ReferralItem extends StatelessWidget {
  final ReferralOffer offer;
  final String? referralCode;
  final VoidCallback onCopy;

  const _ReferralItem({
    required this.offer,
    required this.referralCode,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      elevation: 2,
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
            Text(offer.description, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: referralCode != null ? onCopy : null,
                icon: const Icon(Icons.copy),
                label: const Text(AppStrings.referralCardCopyButton),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

