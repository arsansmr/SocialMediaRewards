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

    return const [
      TaskItem(
        id: 'follow-instagram',
        title: 'Follow on Instagram',
        description: 'Follow our Instagram page to earn reward points.',
        rewardPoints: 50,
        icon: Icons.camera_alt,
        platform: 'INSTAGRAM',
        status: TaskStatus.available,
        active: true,
        opened: false,
        link: 'https://instagram.com',
      ),
      TaskItem(
        id: 'like-post',
        title: 'Like the Post',
        description: 'Like today’s featured post to collect bonus points.',
        rewardPoints: 20,
        icon: Icons.favorite,
        platform: 'INSTAGRAM',
        status: TaskStatus.available,
        active: true,
        opened: false,
        link: 'https://instagram.com',
      ),
      TaskItem(
        id: 'subscribe-youtube',
        title: 'Subscribe on YouTube',
        description: 'Subscribe to our channel and unlock extra points.',
        rewardPoints: 70,
        icon: Icons.play_circle_fill,
        platform: 'YOUTUBE',
        status: TaskStatus.available,
        active: true,
        opened: false,
        link: 'https://youtube.com',
      ),
      TaskItem(
        id: 'share-post',
        title: 'Share the Post',
        description: 'Share the post with your friends to earn more points.',
        rewardPoints: 30,
        icon: Icons.share,
        platform: 'INSTAGRAM',
        status: TaskStatus.available,
        active: true,
        opened: false,
        link: 'https://instagram.com',
      ),
      TaskItem(
        id: 'bonus-task',
        title: 'Bonus Task',
        description: 'Complete all daily tasks to get extra 100 points.',
        rewardPoints: 100,
        icon: Icons.workspace_premium,
        platform: 'OTHER',
        status: TaskStatus.available,
        active: true,
        opened: false,
        link: null,
      ),
    ];
  }

  static Future<List<RewardItem>> fetchRewards() async {
    await Future<void>.delayed(const Duration(milliseconds: 450));

    return const [
      RewardItem(
        id: 'paypal',
        title: 'PayPal',
        description: 'Redeem 5,000 points for instant PayPal cash.',
        category: 'Gift Card',
        cost: 5000,
        redeemed: false,
      ),
      RewardItem(
        id: 'amazon',
        title: 'Amazon Gift Card',
        description: 'Redeem 3,000 points for a popular Amazon gift card.',
        category: 'Gift Card',
        cost: 3000,
        redeemed: false,
      ),
      RewardItem(
        id: 'spotify',
        title: 'Spotify Credit',
        description: 'Redeem 1,500 points for Spotify streaming credit.',
        category: 'Gift Card',
        cost: 1500,
        redeemed: false,
      ),
      RewardItem(
        id: 'netflix',
        title: 'Netflix Credit',
        description: 'Redeem 2,500 points for Netflix streaming credit.',
        category: 'Gift Card',
        cost: 2500,
        redeemed: false,
      ),
      RewardItem(
        id: 'google_play',
        title: 'Google Play',
        description: 'Redeem 2,000 points for Google Play store credit.',
        category: 'Gift Card',
        cost: 2000,
        redeemed: true,
      ),
      RewardItem(
        id: 'mobile_topup',
        title: 'Mobile Top-up',
        description: 'Redeem 500 points for instant prepaid top-up.',
        category: 'Mobile Top-up',
        cost: 500,
        redeemed: false,
      ),
    ];
  }

  static Future<List<ReferralOffer>> fetchReferralOffers() async {
    await Future<void>.delayed(const Duration(milliseconds: 450));

    return const [
      ReferralOffer(
        id: 'ref-1',
        title: 'Invite friends',
        description:
            'Share your code and earn bonus points for each accepted invite.',
        rewardPoints: 120,
      ),
      ReferralOffer(
        id: 'ref-2',
        title: 'Group challenge',
        description:
            'Reach 10 active referrals and unlock special campaign rewards.',
        rewardPoints: 240,
      ),
    ];
  }
}
