import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io' show Platform;
import 'package:http/http.dart' as http;
import '../models/user_profile.dart';
import '../models/platform_task.dart';
import '../models/history_entry.dart';
import '../models/reward_item.dart';
import '../models/referral_offer.dart';

class ApiService {
  static const String _envBaseUrl =
      String.fromEnvironment('API_BASE_URL', defaultValue: '');
  static const String _envApiKey =
      String.fromEnvironment('API_KEY', defaultValue: '');
  static const String _apiKeyHeader = 'X-API-Key';

  static Map<String, String> get _defaultAuthHeaders {
    if (_envApiKey.isNotEmpty) {
      return {_apiKeyHeader: _envApiKey};
    }
    return const {};
  }

  static List<String> get _baseUrlCandidates {
    if (_envBaseUrl.isNotEmpty) {
      return [_envBaseUrl];
    }

    if (Platform.isAndroid) {
      return [
        'http://10.0.2.2:8000/api/v1',
        'http://10.0.2.2:8001/api/v1',
        'http://192.168.5.15:8000/api/v1',
        'http://192.168.5.15:8001/api/v1',
      ];
    }

    if (Platform.isIOS) {
      return ['http://127.0.0.1:8000/api/v1', 'http://127.0.0.1:8001/api/v1'];
    }

    return ['http://127.0.0.1:8000/api/v1', 'http://127.0.0.1:8001/api/v1'];
  }

  static Future<http.Response> _request(
    String method,
    String path, {
    Map<String, String>? headers,
    Object? body,
  }) async {
    const timeout = Duration(seconds: 10);
    Exception? lastException;
    http.Response? lastResponse;
    final attempted = <String>[];

    for (final base in _baseUrlCandidates) {
      attempted.add(base);
      final uri = Uri.parse('$base$path');
      try {
        final mergedHeaders = {
          ..._defaultAuthHeaders,
          if (headers != null) ...headers,
        };
        // debug log to help diagnose connection refusals on devices/emulators
        developer.log('[ApiService] Trying $uri', name: 'ApiService');
        final request = method == 'GET'
            ? http.get(uri, headers: mergedHeaders)
            : http.post(uri, headers: mergedHeaders, body: body);

        final response = await request.timeout(timeout);
        if (response.statusCode >= 200 && response.statusCode < 300) {
          return response;
        }

        lastResponse = response;
      } catch (error) {
        // include base in the exception message for easier diagnosis
        lastException = Exception('[$base] ${error.toString()}');
        // small delay between attempts to avoid spamming immediate retries
        await Future.delayed(const Duration(milliseconds: 150));
      }
    }

    if (lastResponse != null) {
      throw Exception(
          'Failed to request $path: ${lastResponse.statusCode} ${lastResponse.body} (attempted: ${attempted.join(',')})');
    }

    throw lastException ?? Exception('Failed to request $path (attempted: ${attempted.join(',')})');
  }

  static Future<int> registerUser(int userId, {String? referrerCode}) async {
    var path = '/users/$userId/register';
    if (referrerCode != null && referrerCode.isNotEmpty) {
      path = '$path?referrer_code=${Uri.encodeQueryComponent(referrerCode)}';
    }
    final response = await _request('POST', path);
    if (response.statusCode != 200) {
      throw Exception(
          'Failed to register user (${response.statusCode}): ${response.body}');
    }
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return body['user_id'] as int;
  }

  static Future<UserProfile> fetchUserProfile(int userId) async {
    final response = await _request('GET', '/users/$userId/profile');
    return UserProfile.fromJson(jsonDecode(response.body));
  }

  static Future<List<PlatformTask>> fetchUserTasks(int userId) async {
    final response = await _request('GET', '/users/$userId/tasks');
    return (jsonDecode(response.body) as List)
        .map((item) => PlatformTask.fromJson(item))
        .toList();
  }

  static Future<int> completeTask(int userId, String platform) async {
    final response = await _request(
      'POST',
      '/users/$userId/tasks/complete',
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
    final response = await _request(
      'POST',
      '/users/$userId/tasks/open',
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'platform': platform}),
    );
    final body = jsonDecode(response.body);
    if (response.statusCode != 200 || (body is Map && body['opened'] != true)) {
      throw Exception(body['message'] ?? 'Failed to record opened link');
    }
  }

  static Future<List<RewardItem>> fetchRewards() async {
    final response = await _request('GET', '/rewards');
    return (jsonDecode(response.body)['rewards'] as List)
        .map((item) => RewardItem.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  static Future<List<HistoryEntry>> fetchUserHistory(int userId) async {
    final response = await _request('GET', '/users/$userId/history');
    return (jsonDecode(response.body) as List)
        .map((item) => HistoryEntry.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  static Future<List<ReferralOffer>> fetchReferralOffers() async {
    final response = await _request('GET', '/referrals');
    return (jsonDecode(response.body)['referrals'] as List)
        .map((item) => ReferralOffer.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  static Future<List<RewardItem>> fetchUserRewards(int userId) async {
    final response = await _request('GET', '/users/$userId/rewards');
    return (jsonDecode(response.body)['rewards'] as List)
        .map((item) => RewardItem.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  static Future<int> redeemReward(int userId, String rewardId) async {
    final response = await _request(
      'POST',
      '/users/$userId/rewards/redeem',
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'reward_id': rewardId}),
    );
    final body = jsonDecode(response.body);
    if (response.statusCode != 200 ||
        (body is Map && body['redeemed'] != true)) {
      throw Exception(
          body['detail'] ?? body['message'] ?? 'Failed to redeem reward');
    }
    return body['balance'] as int;
  }

  static Future<int> convertPointsToMobileCredit(
    int userId,
    int amount,
    String phoneNumber,
    String country,
    String operator,
  ) async {
    final response = await _request(
      'POST',
      '/users/$userId/mobile-topup',
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'amount': amount,
        'phone_number': phoneNumber,
        'country': country,
        'operator': operator,
      }),
    );
    final body = jsonDecode(response.body);
    if (response.statusCode != 200) {
      throw Exception(body['detail'] ?? body['message'] ?? 'Failed to convert points to mobile credit');
    }
    return body['balance'] as int;
  }
}
