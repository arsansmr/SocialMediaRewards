class UserProfile {
  final int userId;
  final String code;
  final int balance;
  final int referrals;
  final String language;
  final String? displayName;
  final String? referredBy;
  final int historyCount;

  UserProfile({
    required this.userId,
    required this.code,
    required this.balance,
    required this.referrals,
    required this.language,
    required this.displayName,
    required this.referredBy,
    required this.historyCount,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      userId: json['user_id'] as int,
      code: json['code'] as String,
      balance: json['balance'] as int,
      referrals: json['referrals'] as int,
      language: json['language'] as String,
      displayName: json['display_name'] as String?,
      referredBy: json['referred_by'] as String?,
      historyCount: json['history_count'] as int,
    );
  }
}
