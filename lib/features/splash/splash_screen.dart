import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:hungry_path/core/constants/app_colors.dart';
import 'package:hungry_path/core/constants/app_spacing.dart';
import 'package:hungry_path/core/constants/app_strings.dart';
import 'package:hungry_path/providers/providers.dart';
import 'package:hungry_path/services/consent_service.dart';
import 'package:hungry_path/services/onboarding_service.dart';
import 'package:hungry_path/widgets/common/privacy_consent_dialog.dart';

/// Splash screen migrated from activitySplash.java
/// Entry point with session check and "Get Started" button
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  bool _hasConsent = true;
  bool _hasCompletedOnboarding = true;

  @override
  void initState() {
    super.initState();
    _initSession();
  }

  Future<void> _initSession() async {
    final consentService = ConsentService();
    final onboardingService = OnboardingService();
    
    final hasConsent = await consentService.hasAcceptedCurrentConsent();
    final hasCompletedOnboarding = await onboardingService.hasCompletedOnboarding();
    
    if (!mounted) return;
    setState(() {
      _hasConsent = hasConsent;
      _hasCompletedOnboarding = hasCompletedOnboarding;
    });

    await ref.read(sessionProvider.notifier).init();

    if (!mounted) return;

    final session = ref.read(sessionProvider);
    if (session.isLoggedIn) {
      context.go('/home');
    }
  }

  Future<bool> _ensurePrivacyConsent() async {
    if (_hasConsent) return true;
    
    final accepted = await PrivacyConsentDialog.show(context);
    if (accepted && mounted) {
      setState(() => _hasConsent = true);
    }
    return accepted;
  }

  Future<void> _handleGetStarted() async {
    final consented = await _ensurePrivacyConsent();
    if (!consented || !mounted) return;

    if (!_hasCompletedOnboarding) {
      context.go('/onboarding');
    } else {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: AppGradients.splashGradient,
        ),
        child: Stack(
          children: [
              // Decorative Background Elements
              Positioned(
                top: -50,
                right: -50,
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                ),
              ),
              Positioned(
                bottom: 100,
                left: -30,
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.05),
                  ),
                ),
              ),
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Logo (matching ic_logo.xml - location pin)
                    Container(
                      width: 150,
                      height: 150,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white,
                          width: 4,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.location_on_rounded,
                        size: 80,
                        color: AppColors.primary,
                      ),
                    ),
                    AppSpacing.verticalLg,

                    // App Name
                    const Text(
                      AppStrings.appName,
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 1.2,
                      ),
                    ),
                    AppSpacing.verticalSm,

                    // Tagline
                    Text(
                      AppStrings.tagline,
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white.withValues(alpha: 0.9),
                        letterSpacing: 0.5,
                      ),
                    ),
                    AppSpacing.verticalXl,
                    const SizedBox(height: 32),

                    // Get Started Button
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _handleGetStarted,
                        child: SizedBox(
                          width: 200,
                          height: 56,
                          child: ElevatedButton(
                            onPressed: _handleGetStarted,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppColors.primary,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xxl,
                                vertical: AppSpacing.md,
                              ),
                              elevation: 4,
                              shadowColor: Colors.black.withValues(alpha: 0.2),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: const Text(
                              AppStrings.getStarted,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}
