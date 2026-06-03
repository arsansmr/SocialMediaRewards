class HistoryEntry {
  final int amount;
  final String reason;
  final String type;
  final String timestamp;
  final String? platform;
  final String? link;

  const HistoryEntry({
    required this.amount,
    required this.reason,
    required this.type,
    required this.timestamp,
    this.platform,
    this.link,
  });

  factory HistoryEntry.fromJson(Map<String, dynamic> json) {
    return HistoryEntry(
      amount: json['amount'] as int,
      reason: json['reason'] as String,
      type: json['type'] as String,
      timestamp: json['timestamp'] as String,
      platform: json['platform'] as String?,
      link: json['link'] as String?,
    );
  }
}
