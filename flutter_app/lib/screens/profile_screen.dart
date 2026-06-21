import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../models/history_entry.dart';
import '../providers/app_provider.dart';
import '../widgets/section_header.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final user = app.user;

    if (user == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.person_outline, size: 72, color: AppColors.primary),
              const SizedBox(height: 24),
              Text(
                AppStrings.profileSignInPrompt,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => Navigator.pushReplacementNamed(context, '/login'),
                child: const Text(AppStrings.signInButton),
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: AppStrings.profileTitle,
            subtitle: AppStrings.profileSubtitle,
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF2556F4), Color(0xFF6E8CFF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withAlpha((0.25 * 255).round()),
                  blurRadius: 24,
                  offset: const Offset(0, 16),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 78,
                      height: 78,
                        decoration: BoxDecoration(
                        color: Colors.white.withAlpha((0.18 * 255).round()),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const Icon(Icons.person, color: Colors.white, size: 38),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user.name,
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  )),
                          const SizedBox(height: 6),
                          Text(user.handle,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyLarge
                                  ?.copyWith(color: Colors.white70)),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                color: Colors.white.withAlpha((0.18 * 255).round()),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  _rankLabel(user.balance),
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                color: Colors.white.withAlpha((0.18 * 255).round()),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  '${user.streak}-day streak',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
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
                const SizedBox(height: 22),
                Text(AppStrings.profilePerformanceOverview,
                    style: Theme.of(context)
                        .textTheme
                        .bodyLarge
                        ?.copyWith(color: Colors.white70)),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: 160,
                      child: _buildProfileStatTile(
                        context,
                        icon: Icons.workspace_premium,
                        label: 'Rank',
                        value: _rankLabel(user.balance),
                        color: AppColors.secondary,
                      ),
                    ),
                    SizedBox(
                      width: 160,
                      child: _buildProfileStatTile(
                        context,
                        icon: Icons.star,
                        label: 'Score',
                        value: '${user.balance} pts',
                        color: AppColors.primaryContainer,
                      ),
                    ),
                    SizedBox(
                      width: 160,
                      child: _buildProfileStatTile(
                        context,
                        icon: Icons.local_fire_department,
                        label: 'Streak',
                        value: '${user.streak} days',
                        color: AppColors.warning,
                      ),
                    ),
                    SizedBox(
                      width: 160,
                      child: _buildProfileStatTile(
                        context,
                        icon: Icons.task,
                        label: 'Active tasks',
                        value: '${user.activeTasks}',
                        color: AppColors.accent,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(28),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.cardShadow,
                  blurRadius: 18,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Referral code',
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(user.referralCode,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: AppColors.primary,
                              )),
                    ),
                    FilledButton(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: user.referralCode));
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                            content: Text(AppStrings.referralClipboardSuccess)));
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.onPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 14,
                        ),
                      ),
                      child: const Text(AppStrings.referralBannerCopyButton),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  AppStrings.profileReferralDescription,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: AppColors.neutral),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SectionHeader(
            title: AppStrings.profileActionsTitle,
            subtitle: AppStrings.profileActionsSubtitle,
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.cardShadow,
                  blurRadius: 18,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            child: Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(24),
              child: Column(
                children: [
                  _buildMenuTile(
                    context,
                    icon: Icons.settings,
                    title: AppStrings.profileMenuAccountSettingsTitle,
                    subtitle: AppStrings.profileMenuAccountSettingsSubtitle,
                    onTap: () => _showAccountDialog(context),
                  ),
                  _buildMenuTile(
                    context,
                    icon: Icons.payment,
                    title: AppStrings.profileMenuPaymentHistoryTitle,
                    subtitle: AppStrings.profileMenuPaymentHistorySubtitle,
                    onTap: () => _showPaymentHistoryDialog(context),
                  ),
                  _buildMenuTile(
                    context,
                    icon: Icons.redeem,
                    title: AppStrings.profileMenuRedeemHistoryTitle,
                    subtitle: AppStrings.profileMenuRedeemHistorySubtitle,
                    onTap: () => _showRedeemHistoryDialog(context),
                  ),
                  _buildMenuTile(
                    context,
                    icon: Icons.support_agent,
                    title: AppStrings.profileMenuHelpSupportTitle,
                    subtitle: AppStrings.profileMenuHelpSupportSubtitle,
                    onTap: () => _showSupportDialog(context),
                  ),
                  _buildMenuTile(
                    context,
                    icon: Icons.info_outline,
                    title: AppStrings.profileMenuAboutUsTitle,
                    subtitle: AppStrings.profileMenuAboutUsSubtitle,
                    onTap: () => _showAboutDialog(context),
                  ),
                  const Divider(height: 0),
                  Material(
                    color: Colors.transparent,
                    child: ListTile(
                      leading: const Icon(Icons.logout, color: Colors.redAccent),
                      title: const Text(AppStrings.profileLogoutLabel,
                          style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w700)),
                      onTap: () {
                        app.logout();
                        Navigator.pushReplacementNamed(context, '/login');
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileStatTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withAlpha((0.16 * 255).round()),
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withAlpha((0.18 * 255).round()),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: Colors.white70)),
                const SizedBox(height: 4),
                Text(value,
                    style: Theme.of(context)
                        .textTheme
                        .bodyLarge
                        ?.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _rankLabel(int balance) {
    if (balance >= 1500) return 'Diamond';
    if (balance >= 1000) return 'Gold';
    if (balance >= 600) return 'Silver';
    return 'Bronze';
  }

  Widget _buildMenuTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
          child: ListTile(
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.primary.withAlpha((0.12 * 255).round()),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: AppColors.primary),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  void _showAccountDialog(BuildContext context) {
    final app = context.read<AppProvider>();
    final user = app.user;

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(AppStrings.profileAccountDialogTitle),
        content: user == null
            ? const Text(AppStrings.profileNoAccountData)
            : SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${AppStrings.profileNameLabel}: ${user.name}'),
                    const SizedBox(height: 8),
                    Text('${AppStrings.profileHandleLabel}: ${user.handle}'),
                    const SizedBox(height: 8),
                    Text('${AppStrings.profileReferralCodeLabel}: ${user.referralCode}'),
                    const SizedBox(height: 8),
                    Text('${AppStrings.profileBalanceLabel}: ${user.balance} pts'),
                    const SizedBox(height: 8),
                    Text('${AppStrings.profileStreakLabel}: ${user.streak} days'),
                    const SizedBox(height: 8),
                    Text('${AppStrings.profileActiveTasksLabel}: ${user.activeTasks}'),
                    const SizedBox(height: 16),
                    const Text(
                      AppStrings.profileAccountDialogInfo,
                    ),
                  ],
                ),
              ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(AppStrings.profileDialogClose),
          ),
        ],
      ),
    );
  }

  void _showPaymentHistoryDialog(BuildContext context) {
    final app = context.read<AppProvider>();
    final mobileTopups = app.history
        .where((entry) => entry.type == 'mobile_topup')
        .toList();

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(AppStrings.profileTopupHistoryTitle),
        content: SizedBox(
          width: double.maxFinite,
          child: mobileTopups.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    AppStrings.profileNoTopupHistory,
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  itemCount: mobileTopups.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final entry = mobileTopups[index];
                    return _buildHistoryTile(
                      context,
                      entry: entry,
                      icon: Icons.smartphone,
                      iconColor: AppColors.primary,
                    );
                  },
                ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(AppStrings.profileDialogClose),
          ),
        ],
      ),
    );
  }

  void _showRedeemHistoryDialog(BuildContext context) {
    final app = context.read<AppProvider>();
    final redeemEntries = app.history
        .where((entry) => entry.type != 'mobile_topup')
        .toList();

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(AppStrings.profileRedeemHistoryTitle),
        content: SizedBox(
          width: double.maxFinite,
          child: redeemEntries.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    AppStrings.profileNoRedeemHistory,
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  itemCount: redeemEntries.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final entry = redeemEntries[index];
                    return _buildHistoryTile(
                      context,
                      entry: entry,
                      icon: Icons.redeem,
                      iconColor: AppColors.secondary,
                    );
                  },
                ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(AppStrings.profileDialogClose),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryTile(
    BuildContext context, {
    required HistoryEntry entry,
    required IconData icon,
    required Color iconColor,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 8),
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: iconColor.withAlpha((0.18 * 255).round()),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: iconColor, size: 22),
      ),
      title: Text(entry.reason,
          style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(entry.timestamp),
      trailing: Text(
        '-${entry.amount} pts',
        style: const TextStyle(
          color: Colors.redAccent,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  void _showSupportDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(AppStrings.profileSupportTitle),
        content: const SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(AppStrings.profileSupportBodyTitle),
              SizedBox(height: 12),
              Text(AppStrings.profileSupportEmail),
              SizedBox(height: 8),
              Text(AppStrings.profileSupportTelegram),
              SizedBox(height: 8),
              Text(AppStrings.profileSupportResponse),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(AppStrings.profileDialogClose),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(AppStrings.profileAboutTitle),
        content: const SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.profileAboutLine1,
              ),
              SizedBox(height: 12),
              Text(
                AppStrings.profileAboutLine2,
              ),
              SizedBox(height: 12),
              Text(AppStrings.profileAboutVersion),
              SizedBox(height: 8),
              Text(AppStrings.profileAboutFooter),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(AppStrings.profileDialogClose),
          ),
        ],
      ),
    );
  }
}

