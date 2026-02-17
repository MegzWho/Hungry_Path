import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hungry_path/core/constants/app_colors.dart';
import 'package:hungry_path/core/constants/app_spacing.dart';
import 'package:hungry_path/core/constants/app_strings.dart';
import 'package:hungry_path/core/extensions/context_extensions.dart';
import 'package:hungry_path/providers/providers.dart';
import 'package:hungry_path/widgets/common/app_button.dart';
import 'package:hungry_path/widgets/common/app_text_field.dart';

/// Login screen migrated from Login.java
/// User authentication with email/password
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isSubmitting = false;
  Timer? _adminHoldTimer;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _adminHoldTimer?.cancel();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return AppStrings.emailRequired;
    }
    final isValid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmed);
    if (!isValid) {
      return AppStrings.invalidEmail;
    }
    return null;
  }

  String? _validatePassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) {
      return AppStrings.passwordRequired;
    }
    if (password.length < 6) {
      return AppStrings.passwordTooShort;
    }
    return null;
  }

  Future<void> _login() async {
    FocusScope.of(context).unfocus();
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) {
      context.showErrorSnackBar(AppStrings.fixFormErrors);
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;
      await ref.read(sessionProvider.notifier).login(email, password);
      if (mounted) {
        context.go('/home');
      }
    } on Exception catch (error) {
      if (!mounted) return;
      context.showErrorSnackBar('${AppStrings.loginFailed}: $error');
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _startAdminTimer() {
    _adminHoldTimer?.cancel();
    _adminHoldTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) {
        // Navigate to the new Admin Login Portal
        context.go('/admin-login');
      }
    });
  }

  void _cancelAdminTimer() {
    _adminHoldTimer?.cancel();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SingleChildScrollView(
          child: Column(
            children: [
              // Decorative Header
              Stack(
                alignment: Alignment.center,
                children: [
                  // Gradient Background with Curve
                  Container(
                    height: 300,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.gradientStart,
                          AppColors.gradientEnd,
                        ],
                      ),
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(48),
                      ),
                    ),
                  ),
                  // Logo & Branding
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        onTapDown: (_) => _startAdminTimer(),
                        onTapUp: (_) => _cancelAdminTimer(),
                        onTapCancel: () => _cancelAdminTimer(),
                        child: Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.1),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              ),
                            ],
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.3),
                              width: 2,
                            ),
                          ),
                          child: const Icon(
                            Icons.location_on_rounded,
                            size: 64,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      AppSpacing.verticalMd,
                      const Text(
                        'HungryPath',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Find delicious food in Santa Maria',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white.withValues(alpha: 0.9),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              // Login Form
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl,
                  vertical: AppSpacing.xxl,
                ),
                child: Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        AppStrings.welcomeBack,
                        textAlign: TextAlign.center,
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                      ),
                      AppSpacing.verticalLg,

                      // Email Input
                      AppEmailField(
                        controller: _emailController,
                        hint: AppStrings.enterEmail,
                        validator: _validateEmail,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // Password Input
                      AppPasswordField(
                        controller: _passwordController,
                        hint: AppStrings.enterPassword,
                        validator: _validatePassword,
                        onFieldSubmitted: (_) => _login(),
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      // Login Button
                      AppButton(
                        label: AppStrings.login,
                        onPressed: _login,
                        isLoading: _isSubmitting,
                        fullWidth: true,
                        size: AppButtonSize.large,
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      // Sign Up Link
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Don't have an account? ",
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 14,
                            ),
                          ),
                          GestureDetector(
                            onTap: () => context.go('/signup'),
                            child: const Text(
                              'Sign up',
                              style: TextStyle(
                                color: AppColors.secondary,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}
