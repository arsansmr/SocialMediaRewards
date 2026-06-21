import 'user_profile.dart';
import 'platform_task.dart';

class AppUser {
  final String name;
  final String handle;
  final int balance;
  final int referrals;
  final int streak;
  final int activeTasks;
  final String referralCode;
  final String headline;
  final String? referredBy;

  const AppUser({
    required this.name,
    required this.handle,
    required this.balance,
    required this.referrals,
    required this.streak,
    required this.activeTasks,
    required this.referralCode,
    required this.headline,
    required this.referredBy,
  });

  factory AppUser.fromProfile(UserProfile profile, List<PlatformTask> tasks) {
    final displayName = profile.displayName?.trim();
    final name = displayName?.isNotEmpty == true ? displayName! : profile.code;
    final handleBase = profile.code.toLowerCase().replaceAll(RegExp(r"[^a-z0-9_]"), '');
    return AppUser(
      name: name,
      handle: '@$handleBase',
      balance: profile.balance,
      referrals: profile.referrals,
      streak: 0,
      activeTasks: tasks.where((task) => task.active).length,
      referralCode: profile.code,
      headline: profile.referredBy != null && profile.referredBy!.isNotEmpty
          ? 'Joined with referral ${profile.referredBy}'
          : 'Manage your reward tasks in one place.',
      referredBy: profile.referredBy,
    );
  }

  AppUser copyWith({
    String? name,
    String? handle,
    int? balance,
    int? referrals,
    int? streak,
    int? activeTasks,
    String? referralCode,
    String? headline,
    String? referredBy,
  }) {
    return AppUser(
      name: name ?? this.name,
      handle: handle ?? this.handle,
      balance: balance ?? this.balance,
      referrals: referrals ?? this.referrals,
      streak: streak ?? this.streak,
      activeTasks: activeTasks ?? this.activeTasks,
      referralCode: referralCode ?? this.referralCode,
      headline: headline ?? this.headline,
      referredBy: referredBy ?? this.referredBy,
    );
  }
}
