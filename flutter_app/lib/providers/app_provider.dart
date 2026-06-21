import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/app_user.dart';
import '../models/history_entry.dart';
import '../models/platform_task.dart';
import '../models/referral_offer.dart';
import '../models/reward_item.dart';
import '../models/task_item.dart';
import '../models/user_profile.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/dummy_data_service.dart';
import '../firebase_options.dart';

class AppProvider extends ChangeNotifier {
  static const String _userIdKey = 'smr_user_id';
  static const String _appLockEnabledKey = 'smr_app_lock_enabled';
  static const String _appLockPinKey = 'smr_app_lock_pin';
  static const int adminId = 6025968809;

  final AuthService _authService = AuthService();
  String? firebaseUid;
  bool firebaseConfigured = false;

  bool isLoading = true;
  bool initialized = false;
  int selectedIndex = 0;
  int? userId;
  AppUser? user;
  List<TaskItem> tasks = [];
  List<RewardItem> rewards = [];
  List<ReferralOffer> referrals = [];
  List<HistoryEntry> history = [];
  bool appLockEnabled = false;
  bool _adminBonusApplied = false;
  String? appLockPin;
  bool appUnlocked = false;
  int? adminTargetUserId;
  AppUser? adminTargetUser;
  List<HistoryEntry> adminTargetHistory = [];
  String? errorMessage;

  AppProvider() {
    initialized = true;
    initialize();
  }

  Future<void> initialize() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      firebaseUid = _authService.currentUser?.uid;
      // detect whether firebase_options.dart has been populated with real values
      firebaseConfigured = _isFirebaseConfigured();
      userId = prefs.getInt(_userIdKey);
      appLockEnabled = prefs.getBool(_appLockEnabledKey) ?? false;
      appLockPin = prefs.getString(_appLockPinKey);
      appUnlocked = !appLockEnabled;

      if (firebaseUid != null && userId == null) {
        userId = _userIdFromFirebaseUid(firebaseUid!);
        await prefs.setInt(_userIdKey, userId!);
      }

      // Show the first screen immediately and load remote data in the background.
      initialized = true;
      isLoading = false;
      notifyListeners();

      _initializeRemoteData(prefs);
    } catch (error) {
      errorMessage = 'Unable to initialize the app. Please try again.';
      initialized = true;
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _initializeRemoteData(SharedPreferences prefs) async {
    try {
      await _loadCatalogs();

      // Auto-login as admin in debug mode only when explicitly enabled.
      const autoAdminLogin = bool.fromEnvironment('AUTO_ADMIN_LOGIN', defaultValue: false);
      if (userId == null && kDebugMode && autoAdminLogin) {
        try {
          userId = adminId;
          await prefs.setInt(_userIdKey, adminId);
          await _refreshUserData();
        } catch (error) {
          errorMessage = 'Unable to load admin profile in debug mode.';
        }
      } else if (userId != null) {
        try {
          await _refreshUserData();
        } catch (error) {
          errorMessage = 'Unable to load your profile. Check your connection.';
        }
      }
    } catch (error) {
      errorMessage =
          'Unable to load catalog data. Please check your connection.';
    } finally {
      notifyListeners();
    }
  }

  Future<void> _loadCatalogs() async {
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
  }

  Future<void> refreshData() async {
    if (isLoading) return;

    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await _loadCatalogs();
      if (userId != null) {
        await _refreshUserData();
      }
    } catch (error) {
      errorMessage = 'Unable to refresh data. Please try again.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  bool get isAuthenticated => userId != null && user != null;

  static const String _contactMapKey = 'smr_contact_user_map';

  Future<void> login(int userId, {String? referrerCode}) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    this.userId = userId;

    try {
      await ApiService.registerUser(userId, referrerCode: referrerCode);
      await prefs.setInt(_userIdKey, userId);
      await _refreshUserData();
    } catch (error) {
      await prefs.setInt(_userIdKey, userId);
      await _loadOfflineUserData();
      errorMessage =
          'سرور در دسترس نیست؛ اپ به صورت آفلاین اجرا شد. خطا: $error';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, int>> _loadContactMap() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_contactMapKey);
    if (raw == null || raw.isEmpty) {
      return {};
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((key, value) => MapEntry(key, value as int));
    } catch (_) {
      return {};
    }
  }

  String _normalizeSavedContact(String contact, {String? provider}) {
    var normalized = contact.trim();
    if (provider == 'telegram' &&
        normalized.isNotEmpty &&
        !normalized.startsWith('@')) {
      normalized = '@$normalized';
    }
    return normalized;
  }

  Future<void> _saveContactMapping(String contact, int userId,
      {String? provider}) async {
    final prefs = await SharedPreferences.getInstance();
    final map = await _loadContactMap();
    map[_normalizeSavedContact(contact, provider: provider)] = userId;
    await prefs.setString(_contactMapKey, jsonEncode(map));
  }

  Future<int?> _findUserIdByContact(String contact) async {
    final map = await _loadContactMap();
    final provider = contact.contains('@')
        ? 'email'
        : contact.trim().startsWith('@')
            ? 'telegram'
            : null;
    final normalized = _normalizeSavedContact(contact, provider: provider);
    if (map.containsKey(normalized)) {
      return map[normalized];
    }
    if (normalized.startsWith('@')) {
      final withoutAt = normalized.substring(1);
      if (map.containsKey(withoutAt)) {
        return map[withoutAt];
      }
    }
    final withAt = normalized.startsWith('@') ? normalized : '@$normalized';
    return map[withAt];
  }

  Future<void> signUpWithCredentials({
    String? email,
    String? phone,
    String? telegram,
    String? provider,
    String? password,
    String? referrerCode,
  }) async {
    if (provider == 'google') {
      await loginWithGoogle(referrerCode: referrerCode);
      return;
    }

    if (provider == 'email') {
      final normalizedEmail = email?.trim();
      if (normalizedEmail == null || normalizedEmail.isEmpty) {
        throw Exception('Enter your email address to sign up.');
      }
      if (password == null || password.isEmpty) {
        throw Exception('Enter a password to sign up.');
      }
      await signUpWithEmailPassword(
        normalizedEmail,
        password,
        referrerCode: referrerCode,
      );
      return;
    }

    final contact = (email ?? phone ?? telegram ?? '').trim();
    if (contact.isEmpty) {
      throw Exception(
          'Enter your email, phone number, or Telegram ID to sign up.');
    }

    final normalizedContact =
        _normalizeSavedContact(contact, provider: provider);
    final existingUserId = await _findUserIdByContact(normalizedContact);
    if (existingUserId != null) {
      return login(existingUserId, referrerCode: referrerCode);
    }

    final userId = DateTime.now().millisecondsSinceEpoch % 1000000000;
    await login(userId, referrerCode: referrerCode);
    await _saveContactMapping(normalizedContact, userId, provider: provider);
  }

  Future<void> signUpWithEmailPassword(
    String email,
    String password, {
    String? referrerCode,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final credential = await _authService.createUserWithEmailAndPassword(
        email,
        password,
      );
      final uid = credential.user?.uid;
      if (uid == null) {
        throw Exception('Unable to create account.');
      }

      firebaseUid = uid;
      final mappedUserId = _userIdFromFirebaseUid(uid);
      final prefs = await SharedPreferences.getInstance();
      userId = mappedUserId;
      await prefs.setInt(_userIdKey, mappedUserId);
      await login(mappedUserId, referrerCode: referrerCode);
    } on FirebaseAuthException catch (error) {
      if (error.code == 'email-already-in-use') {
        return loginWithEmailPassword(email, password,
            referrerCode: referrerCode);
      }
      errorMessage = error.message;
      rethrow;
    } catch (error) {
      errorMessage = error.toString();
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loginWithEmailPassword(
    String email,
    String password, {
    String? referrerCode,
  }) async {
    if (email.trim().isEmpty || password.isEmpty) {
      throw Exception('Please enter email and password.');
    }

    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final credential = await _authService.signInWithEmailAndPassword(
        email.trim(),
        password,
      );
      final uid = credential.user?.uid;
      if (uid == null) {
        throw Exception('Unable to sign in.');
      }

      firebaseUid = uid;
      final mappedUserId = _userIdFromFirebaseUid(uid);
      final prefs = await SharedPreferences.getInstance();
      userId = mappedUserId;
      await prefs.setInt(_userIdKey, mappedUserId);
      await login(mappedUserId, referrerCode: referrerCode);
    } on FirebaseAuthException catch (error) {
      errorMessage = error.message;
      rethrow;
    } catch (error) {
      errorMessage = error.toString();
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loginWithGoogle({String? referrerCode}) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final credential = await _authService.signInWithGoogle();
      final uid = credential.user?.uid;
      if (uid == null) {
        throw Exception('Unable to obtain Google user information.');
      }
      firebaseUid = uid;
      final mappedUserId = _userIdFromFirebaseUid(uid);
      final prefs = await SharedPreferences.getInstance();
      userId = mappedUserId;
      await prefs.setInt(_userIdKey, mappedUserId);
      await login(mappedUserId, referrerCode: referrerCode);
    } catch (error) {
      errorMessage = error.toString();
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> resetPassword(String email) async {
    if (email.trim().isEmpty) {
      throw Exception('Please enter your email address.');
    }
    await _authService.sendPasswordResetEmail(email.trim());
  }

  Future<void> loginWithContact(String contact, {String? referrerCode}) async {
    final trimmedContact = contact.trim();
    if (trimmedContact.isEmpty) {
      throw Exception('Please enter your email, phone number, or Telegram ID.');
    }

    final mappedUserId = await _findUserIdByContact(trimmedContact);
    if (mappedUserId != null) {
      return login(mappedUserId, referrerCode: referrerCode);
    }

    final numericId = int.tryParse(trimmedContact);
    if (numericId != null) {
      return login(numericId, referrerCode: referrerCode);
    }

    throw Exception('No account found for this email, phone, or Telegram ID.');
  }

  /// True when the current logged-in user is the configured local admin.
  bool get isAdmin => userId != null && userId == adminId;

  Future<void> logout() async {
    await _authService.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userIdKey);
    userId = null;
    firebaseUid = null;
    user = null;
    tasks = [];
    rewards = [];
    referrals = [];
    history = [];
    appUnlocked = false;
    selectedIndex = 0;
    errorMessage = null;
    notifyListeners();
  }

  Future<void> setAppLock(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_appLockEnabledKey, true);
    await prefs.setString(_appLockPinKey, pin);
    appLockEnabled = true;
    appLockPin = pin;
    appUnlocked = false;
    notifyListeners();
  }

  Future<void> disableAppLock() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_appLockEnabledKey);
    await prefs.remove(_appLockPinKey);
    appLockEnabled = false;
    appLockPin = null;
    appUnlocked = true;
    notifyListeners();
  }

  Future<bool> verifyAppPin(String pin) async {
    if (!appLockEnabled || appLockPin == null) {
      appUnlocked = true;
      notifyListeners();
      return true;
    }
    final isValid = appLockPin == pin;
    if (isValid) {
      appUnlocked = true;
      notifyListeners();
    }
    return isValid;
  }

  void resetAppLockSession() {
    if (appLockEnabled) {
      appUnlocked = false;
      notifyListeners();
    }
  }

  int _userIdFromFirebaseUid(String uid) {
    const seed = 5381;
    var hash = seed;
    for (var i = 0; i < uid.length; i++) {
      hash = ((hash << 5) + hash) + uid.codeUnitAt(i);
    }
    final normalized = hash.abs() % 1000000000;
    return normalized == 0 ? 1 : normalized;
  }

  Future<void> _refreshUserData() async {
    if (userId == null) {
      return;
    }

    try {
      final results = await Future.wait<Object?>([
        ApiService.fetchUserProfile(userId!),
        ApiService.fetchUserTasks(userId!),
        ApiService.fetchUserRewards(userId!),
        ApiService.fetchUserHistory(userId!),
      ]);

      final profile = results[0] as UserProfile;
      final apiTasks = results[1] as List<PlatformTask>;
      final userRewards = results[2] as List<RewardItem>;
      final userHistory = results[3] as List<HistoryEntry>;

      user = AppUser.fromProfile(profile, apiTasks);
      rewards = userRewards;
      tasks = apiTasks.map(_mapPlatformTask).toList();
      history = userHistory;

      if (isAdmin && !_adminBonusApplied) {
        user = user!.copyWith(balance: user!.balance + 2000);
        _adminBonusApplied = true;
      }

      notifyListeners();
    } catch (error) {
      errorMessage =
          'Unable to load your profile from the server. Using offline data.';
      await _loadOfflineUserData();
    }
  }

  Future<void> _loadOfflineUserData() async {
    user = await DummyDataService.fetchUser();
    tasks = await DummyDataService.fetchTasks();
    rewards = await DummyDataService.fetchRewards();
    referrals = await DummyDataService.fetchReferralOffers();
    history = [];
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
      platform: task.platform,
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
          .map((item) =>
              item.id == rewardId ? item.copyWith(redeemed: true) : item)
          .toList();
      if (user != null) {
        user = user!.copyWith(balance: newBalance);
      }
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> convertPointsToMobileCredit({
    required int amount,
    required String phoneNumber,
    required String country,
    required String operator,
  }) async {
    if (user == null) {
      throw Exception('User profile is not loaded.');
    }
    if (amount <= 0) {
      throw Exception('Select a valid amount to convert.');
    }
    if (amount > user!.balance) {
      throw Exception('Not enough points to convert.');
    }

    try {
      final newBalance = await ApiService.convertPointsToMobileCredit(
        userId!,
        amount,
        phoneNumber,
        country,
        operator,
      );

      final now = DateTime.now();
      final timestamp =
          '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
      final entry = HistoryEntry(
        amount: -amount,
        reason: 'Mobile top-up to $phoneNumber via $operator in $country',
        type: 'mobile_topup',
        timestamp: timestamp,
        platform: operator,
      );

      history = [entry, ...history];
      user = user!.copyWith(balance: newBalance);
      notifyListeners();
    } catch (error) {
      rethrow;
    }
  }

  // --- Admin helper actions (debug/dev only) ---
  /// Adds points to the currently loaded user (admin or self) and appends a history entry.
  Future<void> adminAddPointsToCurrentUser(int amount,
      {String reason = 'Admin adjustment'}) async {
    if (user == null) return;
    // Update local state immediately for responsiveness.
    final now = DateTime.now();
    final timestamp =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final entry = HistoryEntry(
        amount: amount, reason: reason, type: 'admin', timestamp: timestamp);
    history = [entry, ...history];
    user = user!.copyWith(balance: user!.balance + amount);
    notifyListeners();

    // Attempt to notify backend if available; ignore errors in debug helper.
    try {
      // Note: ApiService does not expose an admin endpoint; this is a best-effort placeholder.
      // await ApiService.adminAdjustBalance(userId!, amount, reason);
    } catch (_) {}
  }

  /// Clears history for the currently loaded user (debug-only local reset).
  Future<void> adminResetCurrentUserHistory() async {
    if (user == null) return;
    history = [];
    notifyListeners();
    try {
      // Placeholder for backend call if available.
    } catch (_) {}
  }

  Future<void> adminLoadTargetUser(int targetUserId) async {
    if (!isAdmin) return;

    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final profile = await ApiService.fetchUserProfile(targetUserId);
      final apiTasks = await ApiService.fetchUserTasks(targetUserId);
      final userHistory = await ApiService.fetchUserHistory(targetUserId);
      adminTargetUserId = targetUserId;
      adminTargetUser = AppUser.fromProfile(profile, apiTasks);
      adminTargetHistory = userHistory;
    } catch (error) {
      errorMessage = 'Unable to load user $targetUserId. $error';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> adminAddPointsToTargetUser(int amount,
      {String reason = 'Admin adjustment'}) async {
    if (!isAdmin || adminTargetUser == null) return;

    final now = DateTime.now();
    final timestamp =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final entry = HistoryEntry(
      amount: amount,
      reason: reason,
      type: 'admin',
      timestamp: timestamp,
    );

    adminTargetHistory = [entry, ...adminTargetHistory];
    adminTargetUser = adminTargetUser!.copyWith(
      balance: adminTargetUser!.balance + amount,
    );
    notifyListeners();
  }

  Future<void> adminResetTargetUserHistory() async {
    if (!isAdmin || adminTargetUser == null) return;
    adminTargetHistory = [];
    notifyListeners();
  }

  bool _isFirebaseConfigured() {
    try {
      final opts = DefaultFirebaseOptions.currentPlatform;
      if (opts.apiKey.contains('REPLACE_WITH') ||
          opts.appId.contains('REPLACE_WITH') ||
          opts.projectId.contains('REPLACE_WITH')) {
        return false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }
}
