import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/app_user.dart';
import '../models/history_entry.dart';
import '../models/platform_task.dart';
import '../models/referral_offer.dart';
import '../models/reward_item.dart';
import '../models/task_item.dart';
import '../services/api_service.dart';
import '../services/dummy_data_service.dart';

class AppProvider extends ChangeNotifier {
  static const String _userIdKey = 'smr_user_id';

  bool isLoading = true;
  bool initialized = false;
  int selectedIndex = 0;
  int? userId;
  AppUser? user;
  List<TaskItem> tasks = [];
  List<RewardItem> rewards = [];
  List<ReferralOffer> referrals = [];
  List<HistoryEntry> history = [];
  String? errorMessage;

  AppProvider() {
    initialize();
  }

  Future<void> initialize() async {
    isLoading = true;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    userId = prefs.getInt(_userIdKey);

    try {
      final results = await Future.wait([
        ApiService.fetchRewards(),
        ApiService.fetchReferralOffers(),
      ]);
      rewards = results[0] as List<RewardItem>;
      referrals = results[1] as List<ReferralOffer>;
    } catch (_) {
      final results = await Future.wait([
        DummyDataService.fetchRewards(),
        DummyDataService.fetchReferralOffers(),
      ]);
      rewards = results[0] as List<RewardItem>;
      referrals = results[1] as List<ReferralOffer>;
    }

    if (userId != null) {
      try {
        await _refreshUserData();
      } catch (error) {
        errorMessage = 'Unable to load your profile. Check your connection.';
      }
    }

    isLoading = false;
    initialized = true;
    notifyListeners();
  }

  bool get isAuthenticated => userId != null && user != null;

  Future<void> login(int userId, {String? referrerCode}) async {
    this.userId = userId;
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_userIdKey, userId);

    try {
      await ApiService.registerUser(userId, referrerCode: referrerCode);
      await _refreshUserData();
    } catch (error) {
      errorMessage = 'Login failed. Please try again.';
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userIdKey);
    userId = null;
    user = null;
    tasks = [];
    rewards = [];
    referrals = [];
    history = [];
    selectedIndex = 0;
    errorMessage = null;
    notifyListeners();
  }

  Future<void> _refreshUserData() async {
    if (userId == null) {
      return;
    }

    final profile = await ApiService.fetchUserProfile(userId!);
    final apiTasks = await ApiService.fetchUserTasks(userId!);
    final userRewards = await ApiService.fetchUserRewards(userId!);
    final userHistory = await ApiService.fetchUserHistory(userId!);
    user = AppUser.fromProfile(profile, apiTasks);
    rewards = userRewards;
    tasks = apiTasks.map(_mapPlatformTask).toList();
    history = userHistory;
    notifyListeners();
  }

  TaskItem _mapPlatformTask(PlatformTask task) {
    final status = task.completed
        ? TaskStatus.completed
        : task.active
            ? TaskStatus.available
            : TaskStatus.locked;

    final description = task.active
        ? task.opened
            ? 'Tap complete after you finished the task.'
            : 'Open the task link to start.'
        : 'This task is currently inactive.';

    return TaskItem(
      id: task.platform,
      title: task.label,
      description: description,
      rewardPoints: task.completed ? 0 : 10,
      icon: _iconForPlatform(task.platform),
      status: status,
      active: task.active,
      opened: task.opened,
      link: task.link,
    );
  }

  IconData _iconForPlatform(String platform) {
    switch (platform.toUpperCase()) {
      case 'TIKTOK':
        return Icons.music_note;
      case 'YOUTUBE':
        return Icons.ondemand_video;
      case 'FACEBOOK':
        return Icons.facebook;
      case 'INSTAGRAM':
        return Icons.camera_alt;
      default:
        return Icons.task_alt;
    }
  }

  void updateIndex(int index) {
    selectedIndex = index;
    notifyListeners();
  }

  Future<void> handleTaskAction(String taskId) async {
    if (userId == null) return;
    final currentTask = tasks.firstWhere(
      (task) => task.id == taskId,
      orElse: () => throw Exception('Task not found'),
    );
    if (currentTask.status == TaskStatus.locked ||
        currentTask.status == TaskStatus.completed) {
      return;
    }

    if (!currentTask.opened) {
      await openTask(taskId);
      return;
    }

    await completeTask(taskId);
  }

  Future<void> openTask(String taskId) async {
    if (userId == null) return;
    final currentTask = tasks.firstWhere((task) => task.id == taskId,
        orElse: () => throw Exception('Task not found'));
    if (currentTask.link == null || currentTask.link!.isEmpty) {
      throw Exception('Task link is not available.');
    }

    isLoading = true;
    notifyListeners();

    try {
      final url = Uri.parse(currentTask.link!);
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        throw Exception('Unable to open the task link.');
      }
      await ApiService.openTaskLink(userId!, taskId);
      tasks = tasks
          .map((item) => item.id == taskId ? item.copyWith(opened: true) : item)
          .toList();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> completeTask(String taskId) async {
    if (userId == null) return;
    final currentTask = tasks.firstWhere(
      (task) => task.id == taskId,
      orElse: () => throw Exception('Task not found'),
    );
    if (currentTask.status == TaskStatus.completed) return;

    isLoading = true;
    notifyListeners();

    try {
      final balance = await ApiService.completeTask(userId!, taskId);
      tasks = tasks
          .map((item) => item.id == taskId
              ? item.copyWith(status: TaskStatus.completed)
              : item)
          .toList();
      if (user != null) {
        user = user!.copyWith(
          balance: balance,
          activeTasks: user!.activeTasks - 1 >= 0 ? user!.activeTasks - 1 : 0,
        );
      }
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> redeemReward(String rewardId) async {
    if (userId == null) return;
    isLoading = true;
    notifyListeners();

    try {
      final newBalance = await ApiService.redeemReward(userId!, rewardId);
      rewards = rewards
          .map((item) => item.id == rewardId
              ? item.copyWith(redeemed: true)
              : item)
          .toList();
      if (user != null) {
        user = user!.copyWith(balance: newBalance);
      }
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
