import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/app_theme.dart';
import 'firebase_options.dart';
import 'providers/app_provider.dart';
import 'screens/admin_screen.dart';
import 'screens/forgot_password_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/wallet_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/lock_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const SocialMediaRewardsApp());
}

class SocialMediaRewardsApp extends StatelessWidget {
  const SocialMediaRewardsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppProvider(),
      child: MaterialApp(
        title: 'Social Media Rewards',
        theme: AppTheme.light(),
        debugShowCheckedModeBanner: false,
        initialRoute: '/splash',
        routes: {
          '/splash': (_) => const SplashScreen(),
          '/entry': (_) => const AppEntryScreen(),
          '/onboarding': (_) => const OnboardingScreen(),
          '/login': (_) => const LoginScreen(),
          '/signup': (_) => const SignupScreen(),
          '/forgot': (_) => const ForgotPasswordScreen(),
          '/home': (_) => const HomeScreen(),
          '/wallet': (_) => const WalletScreen(),
          '/notifications': (_) => const NotificationsScreen(),
          '/admin': (_) => const AdminScreen(),
          '/lock': (_) => const LockScreen(),
        },
      ),
    );
  }
}

class AppEntryScreen extends StatelessWidget {
  const AppEntryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();

    if (!app.initialized) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (app.isAuthenticated) {
      if (app.appLockEnabled && !app.appUnlocked) {
        return const LockScreen();
      }
      return const HomeScreen();
    }

    if (app.userId != null) {
      return const LoginScreen();
    }

    return const OnboardingScreen();
  }
}
