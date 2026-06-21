// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:social_media_rewards/models/app_user.dart';
import 'package:social_media_rewards/providers/app_provider.dart';
import 'package:social_media_rewards/screens/home_screen.dart';

class TestAppProvider extends AppProvider {
  TestAppProvider() {
    initialized = true;
    isLoading = false;
    userId = 1;
    user = const AppUser(
      name: 'Test User',
      handle: '@testuser',
      balance: 1200,
      referrals: 2,
      streak: 4,
      activeTasks: 3,
      referralCode: 'TEST-123',
      headline: 'Enjoy rewards and referrals with a pro dashboard.',
      referredBy: null,
    );
    tasks = const [];
    rewards = const [];
    referrals = const [];
    history = const [];
  }

  @override
  Future<void> initialize() async {
    // Skip initialization during tests.
  }
}

void main() {
  testWidgets('Home screen loads with user data', (WidgetTester tester) async {
    final fakeProvider = TestAppProvider();

    await tester.pumpWidget(
      ChangeNotifierProvider<AppProvider>.value(
        value: fakeProvider,
        child: const MaterialApp(home: HomeScreen()),
      ),
    );

    await tester.pump();

    expect(find.text('Welcome back, Test User'), findsOneWidget);
    expect(find.text('Enjoy rewards and referrals with a pro dashboard.'), findsOneWidget);
  });
}
