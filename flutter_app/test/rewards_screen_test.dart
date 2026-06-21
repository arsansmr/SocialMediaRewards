import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:social_media_rewards/providers/app_provider.dart';
import 'package:social_media_rewards/screens/rewards_screen.dart';
import 'package:social_media_rewards/models/app_user.dart';

class TestAppProvider extends AppProvider {
  TestAppProvider() {
    initialized = true;
    userId = 1;
    user = const AppUser(
      name: 'Test User',
      handle: '@testuser',
      balance: 10000,
      referrals: 3,
      streak: 5,
      activeTasks: 4,
      referralCode: 'TEST123',
      headline: 'Test user for rewards',
      referredBy: null,
    );
    rewards = const [];
  }

  @override
  Future<void> initialize() async {
    // Skip async initialization for tests.
  }
}

void main() {
  testWidgets('Rewards screen shows categories and cards', (WidgetTester tester) async {
    final fakeProvider = TestAppProvider();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChangeNotifierProvider<AppProvider>.value(
            value: fakeProvider,
            child: const RewardsScreen(),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Available rewards'), findsOneWidget);
    expect(find.text('All'), findsWidgets);
    expect(find.text('PayPal'), findsOneWidget);
  });
}
