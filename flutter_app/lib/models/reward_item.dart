class RewardItem {
  final String id;
  final String title;
  final String description;
  final String category;
  final int cost;
  final bool redeemed;

  const RewardItem({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.cost,
    required this.redeemed,
  });

  factory RewardItem.fromJson(Map<String, dynamic> json) {
    return RewardItem(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      category: json['category'] as String? ?? 'Other',
      cost: json['cost'] as int,
      redeemed: json['redeemed'] as bool,
    );
  }

  RewardItem copyWith({bool? redeemed, String? category}) {
    return RewardItem(
      id: id,
      title: title,
      description: description,
      category: category ?? this.category,
      cost: cost,
      redeemed: redeemed ?? this.redeemed,
    );
  }
}
