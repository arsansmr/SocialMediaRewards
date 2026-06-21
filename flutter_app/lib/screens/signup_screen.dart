import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../providers/app_provider.dart';

enum _SignUpMethod { google, email, phone, telegram }

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _contactController = TextEditingController();
  final _passwordController = TextEditingController();
  final _referrerController = TextEditingController();
  bool _isSubmitting = false;
  _SignUpMethod _selectedMethod = _SignUpMethod.google;

  @override
  void dispose() {
    _contactController.dispose();
    _passwordController.dispose();
    _referrerController.dispose();
    super.dispose();
  }

  String get _contactLabel {
    switch (_selectedMethod) {
      case _SignUpMethod.email:
        return AppStrings.emailAddressLabel;
      case _SignUpMethod.phone:
        return AppStrings.phoneNumberLabel;
      case _SignUpMethod.telegram:
        return AppStrings.telegramIdLabel;
      case _SignUpMethod.google:
      default:
        return AppStrings.emailAddressLabel;
    }
  }

  String get _contactHint {
    switch (_selectedMethod) {
      case _SignUpMethod.email:
        return AppStrings.emailAddressHint;
      case _SignUpMethod.phone:
        return AppStrings.phoneNumberHint;
      case _SignUpMethod.telegram:
        return AppStrings.telegramIdHint;
      case _SignUpMethod.google:
      default:
        return AppStrings.gmailAddressHint;
    }
  }

  String get _submitLabel {
    switch (_selectedMethod) {
      case _SignUpMethod.email:
      case _SignUpMethod.phone:
      case _SignUpMethod.telegram:
        return AppStrings.signUpButton;
      case _SignUpMethod.google:
      default:
        return AppStrings.continueWithGoogle;
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final contactValue = _contactController.text.trim();
    final passwordValue = _passwordController.text;
    final provider = _selectedMethod == _SignUpMethod.google
        ? 'google'
        : _selectedMethod == _SignUpMethod.phone
            ? 'phone'
            : _selectedMethod == _SignUpMethod.telegram
                ? 'telegram'
                : 'email';

    setState(() {
      _isSubmitting = true;
    });

    try {
      await context.read<AppProvider>().signUpWithCredentials(
            email: _selectedMethod == _SignUpMethod.phone ||
                    _selectedMethod == _SignUpMethod.telegram
                ? null
                : contactValue,
            phone: _selectedMethod == _SignUpMethod.phone ? contactValue : null,
            telegram:
                _selectedMethod == _SignUpMethod.telegram ? contactValue : null,
            provider: provider,
            password: _selectedMethod == _SignUpMethod.email ? passwordValue : null,
            referrerCode: _referrerController.text.trim().isEmpty
                ? null
                : _referrerController.text.trim(),
          );
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/home');
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.signupFailedMessage.replaceFirst('%s', error.toString()),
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
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.signUpButton),
        elevation: 0,
        backgroundColor: AppColors.surface,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.backgroundGradientStart,
              AppColors.backgroundGradientEnd,
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  AppStrings.signUpTitle,
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Text(
                  AppStrings.signUpSubtitle,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _buildMethodChip(_SignUpMethod.google,
                        AppStrings.continueWithGoogle, Icons.email),
                    _buildMethodChip(_SignUpMethod.email,
                        AppStrings.continueWithEmail, Icons.alternate_email),
                    _buildMethodChip(_SignUpMethod.phone,
                        AppStrings.continueWithPhone, Icons.phone_android),
                    _buildMethodChip(
                        _SignUpMethod.telegram, AppStrings.telegramIdLabel, Icons.telegram),
                  ],
                ),
                const SizedBox(height: 20),
                Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_selectedMethod != _SignUpMethod.google) ...[
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _contactController,
                          keyboardType: _selectedMethod == _SignUpMethod.phone
                              ? TextInputType.phone
                              : TextInputType.text,
                          decoration: InputDecoration(
                            labelText: _contactLabel,
                            prefixIcon: Icon(
                              _selectedMethod == _SignUpMethod.phone
                                  ? Icons.phone
                                  : _selectedMethod == _SignUpMethod.telegram
                                      ? Icons.telegram
                                      : Icons.mail_outline,
                            ),
                            hintText: _contactHint,
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              final fieldName = _selectedMethod == _SignUpMethod.phone
                                  ? AppStrings.phoneNumberLabel
                                  : _selectedMethod == _SignUpMethod.telegram
                                      ? AppStrings.telegramIdLabel
                                      : AppStrings.emailAddressLabel;
                              return AppStrings.signupInvalidContact
                                  .replaceFirst('%s', fieldName);
                            }
                            if (_selectedMethod == _SignUpMethod.email &&
                                !value.contains('@')) {
                              return AppStrings.signupValidEmailError;
                            }
                            if (_selectedMethod == _SignUpMethod.telegram &&
                                value.trim().replaceFirst('@', '').isEmpty) {
                              return AppStrings.signupValidTelegramError;
                            }
                            return null;
                          },
                        ),
                      ],
                      if (_selectedMethod == _SignUpMethod.email) ...[
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: true,
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.lock_outline),
                            labelText: AppStrings.passwordLabel,
                            hintText: AppStrings.passwordHint,
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return AppStrings.passwordRequiredError;
                            }
                            if (value.length < 6) {
                              return AppStrings.passwordMinLengthError;
                            }
                            return null;
                          },
                        ),
                      ],
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _referrerController,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.confirmation_num_outlined),
                          labelText: AppStrings.referralCodeOptional,
                          hintText: AppStrings.referralCodeHint,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        AppStrings.signupReferralHelper,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: AppColors.neutral),
                      ),
                      const SizedBox(height: 18),
                      FilledButton(
                        onPressed: _isSubmitting ? null : _submit,
                        child: _isSubmitting
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(_submitLabel),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                TextButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => Navigator.pushReplacementNamed(context, '/login'),
                  child: const Text(AppStrings.alreadyHaveAccount),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMethodChip(_SignUpMethod method, String title, IconData icon) {
    final selected = _selectedMethod == method;
    return SizedBox(
      width: 148,
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedMethod = method;
            _contactController.clear();
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? AppColors.primary
                  : AppColors.neutral.withAlpha(90),
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppColors.primary.withAlpha(30),
                      blurRadius: 18,
                      offset: const Offset(0, 10),
                    )
                  ]
                : null,
          ),
          child: Column(
            children: [
              Icon(icon, color: selected ? Colors.white : AppColors.primary),
              const SizedBox(height: 10),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: selected ? Colors.white : AppColors.onSurface,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
