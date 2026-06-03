import 'package:flutter/material.dart';
import '../models/app_user.dart';
import '../models/referral_offer.dart';
import '../models/reward_item.dart';
import '../models/task_item.dart';

class DummyDataService {
  DummyDataService._();

  static Future<AppUser> fetchUser() async {
    await Future<void>.delayed(const Duration(milliseconds: 500));

    return const AppUser(
      name: 'Avery Li',
      handle: '@socialavery',
      balance: 1240,
      referrals: 18,
      streak: 9,
      activeTasks: 5,
      referralCode: 'SMR-AVERY19',
      headline: 'Launch your next reward streak with social sharing.',
      referredBy: 'SMR-INVITE12',
    );
  }

  static Future<List<TaskItem>> fetchTasks() async {
    await Future<void>.delayed(const Duration(milliseconds: 450));

    return [
      const TaskItem(
        id: 'task-boost',
        title: 'Boost a story',
        description: 'Share a brand story to your followers and earn points.',
        rewardPoints: 95,
        icon: Icons.trending_up,
        status: TaskStatus.available,
        active: true,
        opened: false,
        link: 'https://example.com/boost',
      ),
      const TaskItem(
        id: 'task-follow',
        title: 'Follow a page',
        description: 'Follow an official partner account for bonus points.',
        rewardPoints: 75,
        icon: Icons.person_add,
        status: TaskStatus.available,
        active: true,
        opened: false,
        link: 'https://example.com/follow',
      ),
      const TaskItem(
        id: 'task-comment',
        title: 'Comment on a post',
        description: 'Engage with a trending post to unlock extra reward coins.',
        rewardPoints: 60,
        icon: Icons.comment,
        status: TaskStatus.completed,
        active: true,
        opened: true,
        link: 'https://example.com/comment',
      ),
      const TaskItem(
        id: 'task-video',
        title: 'Watch short video',
        description: 'Watch a short insight video to earn referral-ready credits.',
        rewardPoints: 45,
        icon: Icons.ondemand_video,
        status: TaskStatus.available,
        active: false,
        opened: false,
        link: null,
      ),
    ];
  }

  static Future<List<RewardItem>> fetchRewards() async {
    await Future<void>.delayed(const Duration(milliseconds: 450));

    return const [
      RewardItem(
        id: 'reward-giftcard',
        title: 'Amazon Gift Card',
        description: 'Redeem 1,500 points for a \$10 Amazon gift card.',
        cost: 1500,
        redeemed: false,
      ),
      RewardItem(
        id: 'reward-superboost',
        title: 'Profile Superboost',
        description: 'Use 950 points to make your profile visible to more brands.',
        cost: 950,
        redeemed: false,
      ),
      RewardItem(
        id: 'reward-voucher',
        title: 'Coffee Voucher',
        description: 'Redeem 700 points for a local coffee voucher.',
        cost: 700,
        redeemed: true,
      ),
    ];
  }

  static Future<List<ReferralOffer>> fetchReferralOffers() async {
    await Future<void>.delayed(const Duration(milliseconds: 450));

    return const [
      ReferralOffer(
        id: 'ref-1',
        title: 'Invite friends',
        description: 'Share your code and earn bonus points for each accepted invite.',
        rewardPoints: 120,
      ),
      ReferralOffer(
        id: 'ref-2',
        title: 'Group challenge',
        description: 'Reach 10 active referrals and unlock special campaign rewards.',
        rewardPoints: 240,
      ),
    ];
  }
}
