class RewardItem {
  final String id;
  final String title;
  final String description;
  final int cost;
  final bool redeemed;

  const RewardItem({
    required this.id,
    required this.title,
    required this.description,
    required this.cost,
    required this.redeemed,
  });

  factory RewardItem.fromJson(Map<String, dynamic> json) {
    return RewardItem(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      cost: json['cost'] as int,
      redeemed: json['redeemed'] as bool,
    );
  }

  RewardItem copyWith({bool? redeemed}) {
    return RewardItem(
      id: id,
      title: title,
      description: description,
      cost: cost,
      redeemed: redeemed ?? this.redeemed,
    );
  }
}
