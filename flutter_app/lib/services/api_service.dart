import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/user_profile.dart';
import '../models/platform_task.dart';
import '../models/history_entry.dart';
import '../models/reward_item.dart';
import '../models/referral_offer.dart';

class ApiService {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api/v1',
  );

  static Future<int> registerUser(int userId, {String? referrerCode}) async {
    var uri = Uri.parse('$baseUrl/users/$userId/register');
    if (referrerCode != null && referrerCode.isNotEmpty) {
      uri = uri.replace(queryParameters: {'referrer_code': referrerCode});
    }
    final response = await http.post(uri);
    if (response.statusCode != 200) {
      throw Exception(
          'Failed to register user (${response.statusCode}): ${response.body}');
    }
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return body['user_id'] as int;
  }

  static Future<UserProfile> fetchUserProfile(int userId) async {
    final url = Uri.parse('$baseUrl/users/$userId/profile');
    final response = await http.get(url);
    if (response.statusCode != 200) {
      throw Exception(
          'Failed to load user profile (${response.statusCode}): ${response.body}');
    }
    return UserProfile.fromJson(jsonDecode(response.body));
  }

  static Future<List<PlatformTask>> fetchUserTasks(int userId) async {
    final url = Uri.parse('$baseUrl/users/$userId/tasks');
    final response = await http.get(url);
    if (response.statusCode != 200) {
      throw Exception(
          'Failed to load tasks (${response.statusCode}): ${response.body}');
    }
    return (jsonDecode(response.body) as List)
        .map((item) => PlatformTask.fromJson(item))
        .toList();
  }

  static Future<int> completeTask(int userId, String platform) async {
    final url = Uri.parse('$baseUrl/users/$userId/tasks/complete');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'platform': platform}),
    );
    final body = jsonDecode(response.body);
    if (response.statusCode != 200 ||
        (body is Map && body['success'] == false)) {
      throw Exception(body['message'] ?? 'Failed to complete task');
    }
    return body['balance'] as int;
  }

  static Future<void> openTaskLink(int userId, String platform) async {
    final url = Uri.parse('$baseUrl/users/$userId/tasks/open');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'platform': platform}),
    );
    final body = jsonDecode(response.body);
    if (response.statusCode != 200 || (body is Map && body['opened'] != true)) {
      throw Exception(body['message'] ?? 'Failed to record opened link');
    }
  }

  static Future<List<RewardItem>> fetchRewards() async {
    final url = Uri.parse('$baseUrl/rewards');
    final response = await http.get(url);
    if (response.statusCode != 200) {
      throw Exception('Failed to load rewards (${response.statusCode}): ${response.body}');
    }
    return (jsonDecode(response.body)['rewards'] as List)
        .map((item) => RewardItem.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  static Future<List<HistoryEntry>> fetchUserHistory(int userId) async {
    final url = Uri.parse('$baseUrl/users/$userId/history');
    final response = await http.get(url);
    if (response.statusCode != 200) {
      throw Exception('Failed to load history (${response.statusCode}): ${response.body}');
    }
    return (jsonDecode(response.body) as List)
        .map((item) => HistoryEntry.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  static Future<List<ReferralOffer>> fetchReferralOffers() async {
    final url = Uri.parse('$baseUrl/referrals');
    final response = await http.get(url);
    if (response.statusCode != 200) {
      throw Exception('Failed to load referral offers (${response.statusCode}): ${response.body}');
    }
    return (jsonDecode(response.body)['referrals'] as List)
        .map((item) => ReferralOffer.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  static Future<List<RewardItem>> fetchUserRewards(int userId) async {
    final url = Uri.parse('$baseUrl/users/$userId/rewards');
    final response = await http.get(url);
    if (response.statusCode != 200) {
      throw Exception('Failed to load rewards (${response.statusCode}): ${response.body}');
    }
    return (jsonDecode(response.body)['rewards'] as List)
        .map((item) => RewardItem.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  static Future<int> redeemReward(int userId, String rewardId) async {
    final url = Uri.parse('$baseUrl/users/$userId/rewards/redeem');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'reward_id': rewardId}),
    );
    final body = jsonDecode(response.body);
    if (response.statusCode != 200 || (body is Map && body['redeemed'] != true)) {
      throw Exception(body['detail'] ?? body['message'] ?? 'Failed to redeem reward');
    }
    return body['balance'] as int;
  }
}
