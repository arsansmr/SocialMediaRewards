class ReferralOffer {
  final String id;
  final String title;
  final String description;
  final int rewardPoints;

  const ReferralOffer({
    required this.id,
    required this.title,
    required this.description,
    required this.rewardPoints,
  });

  factory ReferralOffer.fromJson(Map<String, dynamic> json) {
    return ReferralOffer(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      rewardPoints: json['reward_points'] as int,
    );
  }
}
