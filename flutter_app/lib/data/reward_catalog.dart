import '../models/reward_item.dart';

const List<String> rewardCategories = [
  'All',
  'Gift Card',
  'Mobile Top-up',
  'Other',
];

const List<RewardItem> rewardCatalog = [
  RewardItem(
    id: 'paypal',
    title: 'PayPal',
    description: 'Instant PayPal gift card for your earned points.',
    category: 'Gift Card',
    cost: 5000,
    redeemed: false,
  ),
  RewardItem(
    id: 'amazon',
    title: 'Amazon',
    description: 'Amazon gift card for shopping and delivery.',
    category: 'Gift Card',
    cost: 3000,
    redeemed: false,
  ),
  RewardItem(
    id: 'google_play',
    title: 'Google Play',
    description: 'Google Play credit for apps, movies and games.',
    category: 'Gift Card',
    cost: 2000,
    redeemed: false,
  ),
  RewardItem(
    id: 'itunes',
    title: 'iTunes',
    description: 'iTunes / App Store credit for premium apps.',
    category: 'Gift Card',
    cost: 2000,
    redeemed: false,
  ),
  RewardItem(
    id: 'spotify',
    title: 'Spotify',
    description: 'Spotify credit for music and podcasts.',
    category: 'Gift Card',
    cost: 1500,
    redeemed: false,
  ),
  RewardItem(
    id: 'netflix',
    title: 'Netflix',
    description: 'Netflix credit for streaming your favorite shows.',
    category: 'Gift Card',
    cost: 2500,
    redeemed: false,
  ),
  RewardItem(
    id: 'mobile_topup',
    title: 'Mobile Topup',
    description: 'Instant recharge voucher for mobile operators.',
    category: 'Mobile Topup',
    cost: 500,
    redeemed: false,
  ),
  RewardItem(
    id: 'premium_voucher',
    title: 'Premium Voucher',
    description: 'Exclusive premium perks and app boost access.',
    category: 'Other',
    cost: 4000,
    redeemed: false,
  ),
];
