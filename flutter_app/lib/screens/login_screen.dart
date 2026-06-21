import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../providers/app_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _contactController = TextEditingController();
  final _passwordController = TextEditingController();
  final _referrerController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _contactController.dispose();
    _passwordController.dispose();
    _referrerController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final contactValue = _contactController.text.trim();
    final passwordValue = _passwordController.text;
    final referralCode = _referrerController.text.trim();

    final appProvider = context.read<AppProvider>();
    try {
      if (contactValue.contains('@')) {
        if (passwordValue.isEmpty) {
          throw Exception(AppStrings.passwordRequiredError);
        }
        await appProvider.loginWithEmailPassword(
          contactValue,
          passwordValue,
          referrerCode: referralCode.isEmpty ? null : referralCode,
        );
      } else if (passwordValue.isNotEmpty) {
        throw Exception(AppStrings.passwordEmailOnlyError);
      } else {
        await appProvider.loginWithContact(
          contactValue,
          referrerCode: referralCode.isEmpty ? null : referralCode,
        );
      }
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/home');
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.loginFailedMessage.replaceFirst('%s', error.toString()),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() {
      _isSubmitting = true;
    });

    final appProvider = context.read<AppProvider>();
    try {
      await appProvider.loginWithGoogle();
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/home');
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.loginFailedMessage.replaceFirst('%s', error.toString()),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appProvider = context.watch<AppProvider>();

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text(AppStrings.loginTitle),
        elevation: 0,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.backgroundGradientStart,
                  AppColors.primary,
                  AppColors.backgroundGradientEnd,
                ],
              ),
            ),
          ),
          Positioned(
            top: -70,
            left: -50,
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                    colors: [
                    Colors.white.withAlpha((0.28 * 255).round()),
                    Colors.transparent
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -60,
            right: -40,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                    colors: [
                    Colors.white.withAlpha((0.16 * 255).round()),
                    Colors.transparent
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!appProvider.firebaseConfigured) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.amberAccent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Firebase not configured — authentication may be limited. See README_FIREBASE.md',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.black87),
                        ),
                      ),
                    ],
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        AppStrings.loginSubtitle,
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                        color: Colors.white.withAlpha((0.12 * 255).round()),
                        borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                            color: Colors.white.withAlpha((0.14 * 255).round())),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withAlpha((0.08 * 255).round()),
                            blurRadius: 24,
                            offset: const Offset(0, 16),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.loginInfoTitle,
                            style: Theme.of(context)
                                .textTheme
                                .bodyLarge
                                ?.copyWith(color: Colors.white70, height: 1.5),
                          ),
                          const SizedBox(height: 22),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.white.withAlpha((0.20 * 255).round()),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: const Icon(Icons.shield,
                                    color: Colors.white),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  AppStrings.loginInfoSubtitle,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(color: Colors.white70),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    Container(
                      padding: const EdgeInsets.all(26),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: AppColors.primaryContainer),
                        boxShadow: const [
                          BoxShadow(
                            color: AppColors.cardShadow,
                            blurRadius: 28,
                            offset: Offset(0, 16),
                          ),
                        ],
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Container(
                                  height: 56,
                                  width: 56,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        AppColors.primary,
                                        AppColors.secondary
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: const Icon(Icons.lock_open,
                                      color: Colors.white),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Text(
                                    AppStrings.loginTitle,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 28),
                            Text(
                              AppStrings.loginDescription,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: AppColors.neutral),
                            ),
                            const SizedBox(height: 18),
                            FilledButton.icon(
                              icon: const Icon(Icons.login),
                              label: const Text(AppStrings.continueWithGoogle),
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: AppColors.primary,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(22),
                                ),
                              ),
                              onPressed: _isSubmitting ? null : _signInWithGoogle,
                            ),
                            const SizedBox(height: 18),
                            TextFormField(
                              controller: _contactController,
                              keyboardType: TextInputType.text,
                              decoration: const InputDecoration(
                                prefixIcon: Icon(Icons.person_outline),
                                labelText: AppStrings.loginFieldLabel,
                                hintText: AppStrings.loginFieldHint,
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return AppStrings.loginRequiredContactError;
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _referrerController,
                              decoration: const InputDecoration(
                                prefixIcon:
                                    Icon(Icons.confirmation_num_outlined),
                                labelText: AppStrings.referralCodeOptional,
                                hintText: AppStrings.referralCodeHint,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              AppStrings.loginReferralInfo,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: AppColors.neutral),
                            ),
                            if (appProvider.errorMessage != null) ...[
                              const SizedBox(height: 16),
                              Text(
                                appProvider.errorMessage!,
                                style: const TextStyle(color: Colors.red),
                              ),
                            ],
                            const SizedBox(height: 24),
                            FilledButton(
                              onPressed: _isSubmitting ? null : _submit,
                              child: _isSubmitting
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Text(AppStrings.signInButton),
                            ),
                            const SizedBox(height: 12),
                            TextButton(
                              onPressed: _isSubmitting
                                  ? null
                                  : () => Navigator.pushNamed(context, '/forgot'),
                              child: const Text('Forgot password?'),
                            ),
                            const SizedBox(height: 12),
                            if (kDebugMode)
                              TextButton(
                                onPressed: _isSubmitting
                                    ? null
                                    : () async {
                                        final scaffoldMessenger =
                                            ScaffoldMessenger.of(context);
                                        final navigator = Navigator.of(context);
                                        final appProvider =
                                            context.read<AppProvider>();
                                        setState(() => _isSubmitting = true);
                                        try {
                                          await appProvider
                                              .login(AppProvider.adminId);
                                          if (!mounted) return;
                                          navigator
                                              .pushReplacementNamed('/home');
                                        } catch (error) {
                                          if (!mounted) return;
                                          scaffoldMessenger.showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                  'Admin login failed: $error'),
                                            ),
                                          );
                                        } finally {
                                          if (mounted) {
                                            setState(() {
                                              _isSubmitting = false;
                                            });
                                          }
                                        }
                                      },
                                child: const Text(AppStrings.loginAdminQuickButton),
                              ),
                            const SizedBox(height: 16),
                            TextButton(
                              onPressed: _isSubmitting
                                  ? null
                                  : () => Navigator.pushReplacementNamed(
                                      context, '/signup'),
                              child: const Text(AppStrings.createAccount),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              AppStrings.loginUserIdHint,
                              style: Theme.of(context).textTheme.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              AppStrings.supportHint,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: AppColors.neutral),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

